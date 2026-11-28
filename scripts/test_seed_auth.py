#!/usr/bin/env python3
"""Sign in to a seeded Supabase instance and check each account's database access."""

import json
import os
import sys
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen


def fixture_id(number):
    return f"00000000-0000-4000-8000-{number:012}"


# IDs match supabase/seed.sql. Each request runs with the signed-in person's token.
ACCOUNTS = (
    ("admin", 101, "admin", (201, 202, 203)),
    ("amina", 102, "teacher", (201, 202, 203)),
    ("yusuf", 103, "teacher", ()),
    ("bilal", 104, "teacher", ()),
    ("ahmed", 105, "student", (201,)),
    ("maryam", 106, "student", (202,)),
    ("zayd", 107, "student", (203,)),
    ("ahmed.parent", 108, "parent", (201,)),
    ("maryam.parent", 109, "parent", (202,)),
    ("zayd.parent", 110, "parent", (203,)),
)


def configuration():
    values = {}
    env_file = Path(__file__).resolve().parents[1] / "app" / ".env"
    if env_file.is_file():
        for line in env_file.read_text().splitlines():
            key, separator, value = line.strip().partition("=")
            if separator and key in {"SUPABASE_URL", "SUPABASE_ANON_KEY"}:
                values[key] = value.strip().strip("\"'")
    values.update(os.environ)
    url = values.get("SUPABASE_URL")
    key = values.get("SUPABASE_ANON_KEY")
    if not url or not key:
        raise ValueError("Set SUPABASE_URL and SUPABASE_ANON_KEY or put them in app/.env.")
    return url.rstrip("/"), key


def request(url, key, path, token=None, payload=None):
    headers = {"apikey": key, "Accept": "application/json"}
    data = None
    if token:
        headers["Authorization"] = f"Bearer {token}"
    if payload is not None:
        headers["Content-Type"] = "application/json"
        data = json.dumps(payload).encode()
    with urlopen(Request(url + path, data=data, headers=headers), timeout=15) as response:
        return json.load(response)


def check_account(url, key, login, number, role, pupils):
    email = login + "@madrasa.test"
    session = request(url, key, "/auth/v1/token?grant_type=password",
                      payload={"email": email, "password": "Madrasa-Demo-2026!"})
    account_id = fixture_id(number)
    if session["user"]["id"] != account_id:
        raise ValueError("Unexpected authenticated user ID")
    token = session["access_token"]
    profiles = request(url, key, f"/rest/v1/profiles?id=eq.{account_id}&select=id,role", token)
    if profiles != [{"id": account_id, "role": role}]:
        raise ValueError(f"Expected role {role}, received {profiles!r}")
    students = request(url, key, "/rest/v1/students?select=id&order=id.asc", token)
    visible = [row["id"] for row in students]
    expected = [fixture_id(pupil) for pupil in pupils]
    if visible != expected:
        raise ValueError(f"Expected students {expected!r}, received {visible!r}")
    print(f"{email:26} {role:8} {', '.join(visible) or '(no students)'}")


def main():
    try:
        url, key = configuration()
    except (ValueError, OSError) as error:
        print(error, file=sys.stderr)
        return 1
    failures = 0
    for account in ACCOUNTS:
        try:
            check_account(url, key, *account)
        except (HTTPError, URLError, ValueError, KeyError, OSError) as error:
            # Do not print the response body or request headers: these contain credentials.
            print(f"{account[0]}: {error}", file=sys.stderr)
            failures += 1
    return int(failures > 0)


if __name__ == "__main__":
    sys.exit(main())
