#!/usr/bin/env python3
"""Exercise onboarding with isolated fictional users in the project's local Supabase stack.

The public app endpoints perform all actions. Local Auth admin only creates
verified adult users. Fixtures stay in this local stack until its next seed reset.
"""

import json
import secrets
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from urllib.error import HTTPError
from urllib.parse import urlencode, urlsplit
from urllib.request import Request, urlopen
from uuid import uuid4


class ApiFailure(Exception):
    def __init__(self, path, status, code):
        self.status = status
        self.code = code
        super().__init__(f"{path.split('?')[0]} returned HTTP {status} ({code})")


class LocalStack:
    def __init__(self):
        result = subprocess.run(
            ["supabase", "status", "-o", "json"],
            cwd=Path(__file__).resolve().parents[1],
            capture_output=True, check=True, text=True,
        )
        config = json.loads(result.stdout)
        self.url = config["API_URL"].rstrip("/")
        if urlsplit(self.url).hostname not in ("127.0.0.1", "localhost", "::1"):
            raise ValueError("This check only runs on a loopback Supabase stack.")
        self.anon = config["ANON_KEY"]
        self.admin = config["SERVICE_ROLE_KEY"]

    def call(self, path, token=None, data=None, admin=False):
        key = self.admin if admin else self.anon
        request = Request(
            self.url + path,
            data=None if data is None else json.dumps(data).encode(),
            headers={"apikey": key, "Authorization": f"Bearer {token or key}",
                     "Content-Type": "application/json", "Accept": "application/json"},
        )
        try:
            with urlopen(request, timeout=30) as response:
                body = response.read()
        except HTTPError as exc:
            # Codes distinguish routine refusals from unavailable APIs without logging credentials.
            try:
                error = json.loads(exc.read())
                code = error.get("code") or error.get("error_code") or "request refused"
            except (ValueError, AttributeError):
                code = "request failed"
            raise ApiFailure(path, exc.code, code) from None
        return json.loads(body) if body else None

    def user(self, label):
        email = f"{label}-{uuid4().hex}@madrasa.test"
        password = secrets.token_urlsafe(30)
        self.call("/auth/v1/admin/users", admin=True,
                  data={"email": email, "password": password, "email_confirm": True})
        session = self.call("/auth/v1/token?grant_type=password",
                            data={"email": email, "password": password})
        require(session["user"]["email_confirmed_at"], "The fictional adult must be verified")
        return session["access_token"], session["user"]["id"], email

    def rpc(self, token, name, **params):
        return self.call("/rest/v1/rpc/" + name, token, params)

    def rows(self, token, table, columns, **filters):
        query = urlencode({"select": columns, **{k: f"eq.{v}" for k, v in filters.items()}})
        return self.call(f"/rest/v1/{table}?{query}", token)


def require(condition, reason):
    if not condition:
        raise AssertionError(reason)


def expect_refusal(action, expected):
    try:
        action()
    except ApiFailure as exc:
        if (exc.status, exc.code) in expected:
            return
        raise
    raise AssertionError("Action requiring refusal was accepted")


def main():
    stack = LocalStack()
    teacher, old_id, _ = stack.user("first-teacher")
    successor, new_id, _ = stack.user("next-teacher")
    parent, parent_id, parent_email = stack.user("guardian")
    for auth, name in [(teacher, "Fictional Tutor A"), (successor, "Fictional Tutor B")]:
        stack.rpc(auth, "create_provider", p_name=name, p_org=name, p_country="GB", p_individual=True)
    print("Two independent providers registered.")

    invite_args = dict(p_name="Fictional Pupil", p_track="reading", p_email=parent_email)
    invitation = stack.rpc(teacher, "invite_pupil", **invite_args, p_teacher=old_id)
    acceptance = dict(p_code=invitation, p_name="Fictional Guardian", p_language="ur")
    expect_refusal(lambda: stack.rpc(parent, "accept_invitation", **acceptance, p_consent=False),
                   {(400, "P0001")})
    require(stack.rows(teacher, "students", "id") == [], "Consent must precede assignment")
    draft = stack.rpc(parent, "family_signup_open", p_code=invitation)
    require(draft["student_name"] == invite_args["p_name"], "Teacher prefill missing")
    stack.rpc(parent, "family_signup_save", p_draft=draft["draft_id"], p_version=draft["version"],
              p_student_name="Fictional Pupil", p_guardian_name="Fictional Guardian",
              p_guardian_phone="07700 900123", p_language="ur")
    resumed = stack.rpc(parent, "family_signup_open")
    require(resumed["draft_id"] == draft["draft_id"] and resumed["guardian_phone"] == "07700 900123",
            "Saved details must return when the verified parent resumes")
    def finish(_):
        return stack.rpc(parent, "family_signup_finish", p_draft=resumed["draft_id"],
                         p_version=resumed["version"], p_consent=True)

    with ThreadPoolExecutor(max_workers=2) as pool:
        results = list(pool.map(finish, range(2)))
    require(results == [{"status": "completed"}] * 2, "Concurrent submissions must complete exactly once")
    require(stack.rpc(parent, "family_signup_open", p_code=invitation) == {"status": "completed"},
            "A redeemed link must return only the receipt")
    expect_refusal(lambda: stack.rpc(parent, "accept_invitation", **acceptance, p_consent=True),
                   {(400, "P0001")})
    [guardian] = stack.rows(parent, "guardians", "student_id,parent_id,consent_at", parent_id=parent_id)
    require(guardian["consent_at"], "Guardian consent timestamp missing")
    pupil_id = guardian["student_id"]
    [assignment] = stack.rows(teacher, "assignments", "id,org_id,ended_at", student_id=pupil_id, teacher_id=old_id)
    require(assignment["ended_at"] is None, "Accepted assignment must be active")
    print("Verified guardian consent created one active assignment. Invitation replay refused.")

    code = stack.rpc(parent, "child_device_code", p_student=pupil_id)
    redemption = stack.call("/functions/v1/child-login", data={"code": code})
    child_session = stack.call("/auth/v1/verify", data={"token_hash": redemption["token_hash"], "type": "magiclink"})
    child = child_session["access_token"]
    child_id = child_session["user"]["id"]
    require(stack.rows(child, "profiles", "id,role") == [{"id": child_id, "role": "student"}],
            "Device login must receive the pupil's own account")
    expected = [{"id": pupil_id, "profile_id": child_id}]
    require(stack.rows(child, "students", "id,profile_id") == expected, "Wrong pupil login")
    expect_refusal(lambda: stack.call("/functions/v1/child-login", data={"code": code}), {(400, "request refused")})
    print("The device code produced the pupil's own Auth session and its replay was refused.")

    lesson = str(uuid4())
    mark = str(uuid4())
    stack.call("/rest/v1/sessions", teacher, {
        "id": lesson, "student_id": pupil_id, "teacher_id": old_id, "org_id": assignment["org_id"],
        "mode": "in_person", "track": "reading", "attendance": "present",
        "from_word": "1:1:1", "to_word": "1:4:2",
    })
    stack.call("/rest/v1/marks", teacher, {
        "id": mark, "student_id": pupil_id, "session_id": lesson, "created_by": old_id,
        "word_id": "1:4:2", "type": "tajweed",
    })
    stack.call("/functions/v1/end-session", teacher, {"session_id": lesson})
    require(stack.rows(child, "marks", "id", student_id=pupil_id) == [{"id": mark}],
            "Pupil must see the recorded mark before transfer")
    offer = stack.rpc(successor, "invite_pupil", **invite_args, p_teacher=new_id)
    expect_refusal(lambda: stack.rpc(parent, "accept_transfer_invite", p_code=offer,
                                     p_student=pupil_id, p_previous=assignment["id"]), {(400, "P0001")})
    stack.rpc(parent, "request_enrolment_leave", p_student=pupil_id)
    [enrolment] = stack.rows(parent, "enrolments", "id", student_id=pupil_id, status="leave_requested")
    stack.rpc(teacher, "confirm_enrolment_leave", p_enrolment=enrolment["id"])
    stack.rpc(parent, "accept_transfer_invite", p_code=offer, p_student=pupil_id, p_previous=None)
    for token in [parent, child, successor]:
        require(stack.rows(token, "students", "id,profile_id") == expected, "Pupil identity changed")
        require(stack.rows(token, "sessions", "id", student_id=pupil_id) == [{"id":lesson}],
                "Lesson history changed")
        require(stack.rows(token, "marks", "id,word_id", student_id=pupil_id) == [{"id":mark, "word_id":"1:4:2"}],
                "The recorded word mark did not follow the pupil")
    for table in ["students", "sessions", "marks"]:
        require(stack.rows(teacher, table, "id") == [], f"Former teacher retained access to {table}")
    history = stack.rows(parent, "assignments", "teacher_id,ended_at", student_id=pupil_id)
    require(len(history) == 2 and {item["teacher_id"]: item["ended_at"] is None for item in history} ==
            {old_id: False, new_id: True}, "Transfer must close the original assignment and open the new one")
    print("The parent transferred the existing pupil. The new teacher sees the same lesson and word mark. The former teacher has no access.")

    [current] = stack.rows(parent, "assignments", "id,org_id,ended_at", student_id=pupil_id, teacher_id=new_id)
    live = str(uuid4())
    stack.call("/rest/v1/sessions", successor, {
        "id": live, "teacher_id": new_id, "org_id": current["org_id"], "student_id": pupil_id,
        "mode": "online", "track": "reading",
    })
    live_ticket = stack.call("/functions/v1/livekit-token", successor, {"session_id": live})
    require(bool(live_ticket.get("token")), "Active teacher did not receive a room ticket")
    expect_refusal(lambda: stack.rpc(child, "stop_teaching_assignment", p_assignment=current["id"]),
                   {(400, "P0001")})
    stack.rpc(parent, "stop_teaching_assignment", p_assignment=current["id"])
    stack.rpc(parent, "stop_teaching_assignment", p_assignment=current["id"])
    expect_refusal(lambda: stack.call("/functions/v1/livekit-token", successor, {"session_id": live}),
                   {(403, "request refused")})
    [closed] = stack.rows(parent, "sessions", "ended_at", id=live)
    require(closed["ended_at"], "Guardian withdrawal must end an open lesson")
    require(stack.rows(successor, "students", "id") == [], "Withdrawn teacher retained pupil access")
    require(stack.rows(child, "marks", "id", student_id=pupil_id) == [{"id": mark}],
            "Pupil's mark must remain visible without a current teacher")
    invitation = stack.rpc(teacher, "invite_pupil", **invite_args, p_teacher=old_id)
    expect_refusal(lambda: stack.rpc(parent, "browse_madrasas", p_student=pupil_id), {(400, "P0001")})
    stack.rpc(parent, "request_enrolment_leave", p_student=pupil_id)
    [enrolment] = stack.rows(parent, "enrolments", "id", student_id=pupil_id, status="leave_requested")
    stack.rpc(successor, "confirm_enrolment_leave", p_enrolment=enrolment["id"])
    stack.rpc(parent, "browse_madrasas", p_student=pupil_id)
    stack.rpc(parent, "accept_transfer_invite", p_code=invitation, p_student=pupil_id, p_previous=None)
    require(stack.rows(teacher, "marks", "id", student_id=pupil_id) == [{"id": mark}],
            "Consented re-enrolment must preserve the existing pupil")
    print("Guardian ended an active lesson and teaching relationship, then re-enrolled the same pupil later.")



if __name__ == "__main__":
    try:
        main()
    except (ApiFailure, AssertionError, ValueError, KeyError, OSError, subprocess.SubprocessError) as exc:
        sys.exit(f"Onboarding check failed: {exc}")
