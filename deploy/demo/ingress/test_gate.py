#!/usr/bin/env python3
"""Verify the deployed invitation exchange at the edge or directly against its origin."""
import argparse
import base64
import getpass
import hashlib
import hmac
import http.client
from pathlib import Path
import secrets
import socket
import ssl
import sys
import time
from urllib.parse import urlencode


COOKIE = "__Host-madrasa_demo"


def issue_expired(key_file):
    # This fixture expired yesterday. Only the origin reads its signing key.
    payload = f"{int(time.time()) - 86400}.{secrets.token_urlsafe(18)}"
    digest = hmac.digest(key_file.read_bytes(), payload.encode(), hashlib.sha256)
    signature = base64.urlsafe_b64encode(digest).rstrip(b"=").decode()
    return f"{COOKIE}={payload}.{signature}"


def check(ok, outcome):
    if not ok:
        raise RuntimeError(outcome)
    print("PASS", outcome)


def verify(host, origin, invitation, expired):
    context = ssl.create_default_context()

    def call(method, path, *, cookie=None, code=None, websocket=False):
        conn = http.client.HTTPSConnection(host, timeout=15, context=context)
        if origin:
            sock = socket.create_connection((origin, 443), timeout=15)
            conn.sock = context.wrap_socket(sock, server_hostname=host)
        headers = {}
        data = None
        if code is not None:
            headers["Content-Type"] = "application/x-www-form-urlencoded"
            data = urlencode({"code": code}).encode()
        if cookie:
            headers["Cookie"] = cookie
        if websocket:
            headers.update({
                "Upgrade": "websocket", "Connection": "Upgrade",
                "Sec-WebSocket-Version": "13",
                "Sec-WebSocket-Key": base64.b64encode(secrets.token_bytes(16)).decode(),
            })
        if path.startswith("/api/"):
            headers["Authorization"] = "Bearer gate-regression-fixture"
        try:
            conn.request(method, path, body=data, headers=headers)
            response = conn.getresponse()
            return response.status, response.headers, response.read(10_000)
        finally:
            conn.close()

    for verb, path, deny in [
        ("GET", "/", 303), ("HEAD", "/app/?view=family", 303),
        ("HEAD", "/app/index.html", 303), ("HEAD", "/app/main.dart.js", 303),
        ("POST", "/api/auth/v1/token?grant_type=password", 401),
        ("GET", "/api/rest/v1/students", 401), ("GET", "/api/auth/v1/admin/users", 403),
    ]:
        status, headers, _ = call(verb, path)
        redirect = "/family/" if path == "/app/?view=family" else "/invite"
        check(status == deny and (deny != 303 or headers.get("Location", "").endswith(redirect)),
              f"Anonymous {verb} {path} denied ({status})")
    for path in ["/api/realtime/v1/websocket", "/call/rtc"]:
        status, _, _ = call("GET", path, websocket=True)
        check(status == 401, f"Anonymous WebSocket upgrade to {path} denied ({status})")
    status, headers, _ = call("GET", "/invite")
    check(status == 200 and (origin or headers.get("CF-Ray")), "Invitation page reached at selected endpoint")
    status, headers, _ = call("POST", "/invite", code=secrets.token_urlsafe(18))
    check(status == 403 and "Set-Cookie" not in headers, "Incorrect code refused")
    status, headers, _ = call("POST", "/invite", code=invitation)
    received = headers.get("Set-Cookie", "")
    check(status == 303 and all(part in received for part in [
        COOKIE + "=", "Secure", "HttpOnly", "Path=/", "SameSite=Lax", "Max-Age=28800",
    ]), "Valid invitation exchanged for an eight-hour, host-only secure cookie")
    cookie = received.split(";", 1)[0]
    status, headers, page = call("GET", "/", cookie=cookie)
    check(status == 200 and b"/app/?view=family" in page and b"/app/?view=teacher" in page
          and "no-store" in headers.get("Cache-Control", ""), "Gated landing offers both app roles")
    for path in ["/app/?view=teacher", "/app/?view=family", "/app/main.dart.js", "/api/auth/v1/health", "/call/"]:
        status, headers, _ = call("GET" if "/api/" in path or path == "/call/" else "HEAD", path, cookie=cookie)
        check(status == 200 and "no-store" in headers.get("Cache-Control", ""),
              f"Invited {path} available privately ({status})")
    status, _, _ = call("GET", "/api/auth/v1/admin/users", cookie=cookie)
    check(status == 403, "Supabase admin endpoint remains denied after invitation")
    for label, candidate in [("tampered", cookie + "x"), ("expired", expired), ("absent", None)]:
        status, _, _ = call("HEAD", "/app/main.dart.js", cookie=candidate)
        check(status == 303, f"Private JavaScript denied with {label} cookie after a successful fetch")
        status, _, _ = call("GET", "/api/rest/v1/students", cookie=candidate)
        check(status == 401, f"REST denied with {label} cookie")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    fixture = sub.add_parser("expired-fixture", help="Write only an already-expired signed cookie to a pipe")
    fixture.add_argument("--key-file", type=Path, required=True)
    smoke = sub.add_parser("check", help="Read the expired cookie from stdin")
    smoke.add_argument("--host", default="madrasa.khubaib.me")
    smoke.add_argument("--connect-to", help="Origin IP for direct TLS validation using the same hostname")
    smoke.add_argument("--invite-file", type=Path, help="Private file containing the current invitation")
    args = parser.parse_args()
    if args.command == "expired-fixture":
        if sys.stdout.isatty():
            parser.error("Pipe the expired fixture directly to the check command.")
        print(issue_expired(args.key_file))
        return
    expired = sys.stdin.readline().strip()
    if not expired.startswith(COOKIE + "="):
        parser.error("Pipe an expired signed fixture into this check.")
    code = args.invite_file.read_text().strip() if args.invite_file else getpass.getpass("Demo invitation: ")
    verify(args.host, args.connect_to, code, expired)


if __name__ == "__main__":
    try:
        main()
    except (RuntimeError, OSError, ValueError) as error:
        sys.exit("Gate check failed: " + str(error))
