"""Public, invitation-bound family forms. The browser gets a scoped HttpOnly cookie."""
import json
import re
from http.cookies import CookieError, SimpleCookie
from urllib.error import HTTPError
from urllib.request import Request, urlopen

COOKIE = "__Secure-madrasa_family"
RPC = {
    "open": ("family_signup_open", {"p_code"}),
    "save": ("family_signup_save", {"p_draft", "p_version", "p_student_name", "p_guardian_name", "p_guardian_phone", "p_language"}),
    "finish": ("family_signup_finish", {"p_draft", "p_version", "p_consent"}),
}

def upstream(key, route, body, token=None):
    headers = {"Content-Type": "application/json", "apikey": key}
    if token:
        headers["Authorization"] = "Bearer " + token
    req = Request("http://127.0.0.1:18440/" + route, json.dumps(body).encode(), headers)
    with urlopen(req, timeout=8) as response:
        return json.load(response)

def cookie(value, age):
    return f"{COOKIE}={value}; Path=/family/; Max-Age={age}; HttpOnly; Secure; SameSite=Strict"

def handle(handler, public_key, origin):
    def answer(code, body, **headers):
        return handler.answer(code, json.dumps(body).encode(), "application/json", **headers)
    if handler.headers.get("Origin") != origin:
        return answer(403, {"error":"unavailable"})
    command = handler.path.removeprefix("/family/")
    if command not in {"login", "logout", *RPC}:
        return answer(404, {"error":"unavailable"})
    try:
        length = int(handler.headers.get("Content-Length", "0"))
        if handler.headers.get_content_type() != "application/json" or not 0 < length <= 8192:
            return answer(400, {"error":"invalid"})
        data = json.loads(handler.rfile.read(length))
        if not isinstance(data, dict):
            return answer(400, {"error":"invalid"})
        if command == "logout":
            return answer(200, {}, **{"Set-Cookie":cookie("", 0)})
        if command == "login":
            if set(data) != {"code","email","password"} or not all(isinstance(v, str) for v in data.values()) or not re.fullmatch(r"[a-f0-9]{32}",data["code"]):
                return answer(400, {"error":"invalid"})
            session = upstream(public_key, "auth/v1/token?grant_type=password", {"email":data["email"], "password":data["password"]})
            token = session["access_token"]
            # Check the confirmed guardian and invitation together before issuing a cookie.
            result = upstream(public_key, "rest/v1/rpc/family_signup_open", {"p_code":data["code"]}, token)
            if result.get("status") not in ("draft", "completed"):
                return answer(403, {"error":"unavailable"})
            return answer(200, result, **{"Set-Cookie":cookie(token,min(int(session["expires_in"]),3600))})
        cookies = SimpleCookie(handler.headers.get("Cookie",""))
        if COOKIE not in cookies:
            return answer(401, {"error":"signin"})
        name, allowed = RPC[command]
        if set(data) != allowed:
            return answer(400, {"error":"invalid"})
        return answer(200, upstream(public_key, "rest/v1/rpc/" + name, data, cookies[COOKIE].value))
    except HTTPError as error:
        if error.code >= 500:
            return answer(503, {"error":"temporary"})
        if command == "login":
            return answer(403, {"error":"unavailable"})
        if error.code == 401:
            return answer(401, {"error":"signin"}, **{"Set-Cookie":cookie("", 0)})
        try:
            reason = json.load(error).get("message")
        except (ValueError, TypeError):
            reason = None
        if reason == "Draft changed; reopen it":
            return answer(409, {"error":"stale"})
        return answer(403, {"error":"unavailable"})
    except (OSError, TimeoutError):
        return answer(503, {"error":"temporary"})
    except (ValueError, KeyError, CookieError, TypeError):
        return answer(400, {"error":"invalid"})
