#!/usr/bin/env python3
"""Loopback-only invitation exchange and nginx auth_request verifier."""
import hashlib
import hmac
import json
import os
import secrets
import time
from base64 import urlsafe_b64encode
from http.cookies import CookieError, SimpleCookie
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs
from urllib.request import Request, urlopen

state = Path(os.environ["CREDENTIALS_DIRECTORY"])
invite_hash = (state / "invite.sha256").read_text().strip()
signing_key = (state / "cookie.key").read_bytes()
demo_accounts = json.loads((state / "demo-accounts.json").read_text())
site_origin = "https://madrasa.khubaib.me"
cookie_name = "__Host-madrasa_demo"
lifetime = 8 * 3600
form = (Path(__file__).parent / "invite.html").read_bytes()

def signature(payload):
    return urlsafe_b64encode(hmac.digest(signing_key, payload.encode(), "sha256")).rstrip(b"=").decode()

def accepted(header):
    try:
        cookies = SimpleCookie()
        cookies.load(header)
        expiry, nonce, claimed = cookies[cookie_name].value.split(".")
        payload = expiry + "." + nonce
        now = int(time.time())
        return now < int(expiry) <= now + lifetime and hmac.compare_digest(signature(payload), claimed)
    except (KeyError, ValueError, OverflowError, CookieError, TypeError):
        return False

class Gate(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def answer(self, code, body=b"", content_type="text/html; charset=utf-8", **headers):
        self.send_response(code)
        self.send_header("Cache-Control", "private, no-store")
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        for key, value in headers.items():
            self.send_header(key, value)
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(body)

    def quick_login(self, role):
        if not accepted(self.headers.get("Cookie", "")):
            return self.answer(401)
        if self.headers.get("Origin") != site_origin:
            return self.answer(403)
        if role not in ("teacher", "student", "parent"):
            return self.answer(400)
        try:
            email = demo_accounts["accounts"][role]
            request = Request(
                "http://127.0.0.1:18440/auth/v1/token?grant_type=password",
                data=json.dumps({"email": email, "password": demo_accounts["password"]}).encode(),
                headers={"Content-Type": "application/json", "apikey": demo_accounts["public_key"]},
            )
            with urlopen(request, timeout=8) as response:
                result = json.load(response)
            token = result["refresh_token"]
            if not isinstance(token, str) or not token or result["user"]["email"] != email:
                return self.answer(502)
        except (KeyError, TypeError, OSError, ValueError):
            return self.answer(502)
        self.answer(200, json.dumps({"refresh_token": token}).encode(), "application/json")

    def do_GET(self):
        if self.path == "/check":
            self.answer(204 if accepted(self.headers.get("Cookie", "")) else 401)
        elif self.path == "/invite":
            self.answer(200, form.replace(b"{{message}}", b""))
        else:
            self.answer(404)

    do_HEAD = do_GET

    def do_POST(self):
        if self.path.startswith("/family/"):
            from family_intake import handle
            return handle(self, demo_accounts["public_key"], site_origin)
        if self.path != "/invite":
            return self.answer(404)
        if self.headers.get("Origin") not in (None, site_origin):
            return self.answer(403)
        if self.headers.get_content_type() != "application/x-www-form-urlencoded":
            return self.answer(415)
        try:
            size = int(self.headers.get("Content-Length", "-1"))
            if not 0 < size <= 1024:
                return self.answer(400)
            values = parse_qs(self.rfile.read(size).decode("utf-8"), max_num_fields=1)
            if "demo_role" in values:
                role, = values["demo_role"]
                return self.quick_login(role)
            code, = values["code"]
        except (KeyError, ValueError, UnicodeError):
            return self.answer(400)
        if not secrets.compare_digest(hashlib.sha256(code.encode()).hexdigest(), invite_hash):
            return self.answer(403, form.replace(b"{{message}}", b'<p role="alert">Check the invitation code and try again.</p>'))
        payload = f"{int(time.time()) + lifetime}.{secrets.token_urlsafe(18)}"
        cookie = f"{cookie_name}={payload}.{signature(payload)}; Path=/; Max-Age={lifetime}; HttpOnly; Secure; SameSite=Lax"
        self.answer(303, Location="/", **{"Set-Cookie": cookie})

if __name__ == "__main__":
    ThreadingHTTPServer(("127.0.0.1", 18442), Gate).serve_forever()
