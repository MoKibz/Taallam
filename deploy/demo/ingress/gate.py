#!/usr/bin/env python3
"""Loopback-only invitation exchange and nginx auth_request verifier."""
import hashlib
import hmac
import os
import secrets
import time
from base64 import urlsafe_b64encode
from http import HTTPStatus
from http.cookies import CookieError, SimpleCookie
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs

state = Path(os.environ["CREDENTIALS_DIRECTORY"])
invite_hash = (state / "invite.sha256").read_text().strip()
signing_key = (state / "cookie.key").read_bytes()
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

    def answer(self, code, body=b"", **headers):
        self.send_response(code)
        self.send_header("Cache-Control", "private, no-store")
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        for key, value in headers.items():
            self.send_header(key, value)
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(body)

    def do_GET(self):
        if self.path == "/check":
            self.answer(204 if accepted(self.headers.get("Cookie", "")) else 401)
        elif self.path == "/invite":
            self.answer(200, form.replace(b"{{message}}", b""))
        else:
            self.answer(404)

    do_HEAD = do_GET

    def do_POST(self):
        if self.path != "/invite":
            return self.answer(404)
        if self.headers.get("Origin") not in (None, "https://madrasa.khubaib.me"):
            return self.answer(403)
        if self.headers.get_content_type() != "application/x-www-form-urlencoded":
            return self.answer(415)
        try:
            size = int(self.headers.get("Content-Length", "-1"))
            if not 0 < size <= 1024:
                return self.answer(400)
            values = parse_qs(self.rfile.read(size).decode("utf-8"), max_num_fields=1)
            code, = values["code"]
        except (KeyError, ValueError, UnicodeError):
            return self.answer(400)
        if not secrets.compare_digest(hashlib.sha256(code.encode()).hexdigest(), invite_hash):
            return self.answer(403, form.replace(b"{{message}}", b'<p role="alert">Check the invitation code and try again.</p>'))
        payload = f"{int(time.time()) + lifetime}.{secrets.token_urlsafe(18)}"
        cookie = f"{cookie_name}={payload}.{signature(payload)}; Path=/; Max-Age={lifetime}; HttpOnly; Secure; SameSite=Lax"
        self.answer(303, Location="/", **{"Set-Cookie": cookie})

ThreadingHTTPServer(("127.0.0.1", 18442), Gate).serve_forever()
