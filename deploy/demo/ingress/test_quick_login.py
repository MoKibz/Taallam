"""HTTP-level checks for the invited demo account exchange."""
import hashlib
import http.client
import importlib.util
import io
import json
import os
import tempfile
import threading
import unittest
from pathlib import Path
from unittest.mock import patch
from urllib.parse import urlencode


class QuickLoginTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        accounts = {role: role + "@example.invalid" for role in ("teacher", "student", "parent")}
        with tempfile.TemporaryDirectory() as tmp, patch.dict(os.environ, CREDENTIALS_DIRECTORY=tmp):
            root = Path(tmp)
            (root / "invite.sha256").write_text(hashlib.sha256(b"invitation").hexdigest())
            (root / "cookie.key").write_bytes(b"fixture-key")
            (root / "demo-accounts.json").write_text(json.dumps({
                "accounts": accounts, "password": "fixture-password", "public_key": "fixture-anon",
            }))
            spec = importlib.util.spec_from_file_location("demo_gate", Path(__file__).with_name("gate.py"))
            cls.gate = importlib.util.module_from_spec(spec)
            spec.loader.exec_module(cls.gate)
        cls.server = cls.gate.ThreadingHTTPServer(("127.0.0.1", 0), cls.gate.Gate)
        cls.worker = threading.Thread(target=cls.server.serve_forever)
        cls.worker.start()

    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown()
        cls.server.server_close()
        cls.worker.join()

    def post(self, fields, cookie="", origin="https://madrasa.khubaib.me"):
        conn = http.client.HTTPConnection(*self.server.server_address, timeout=5)
        headers = {"Content-Type": "application/x-www-form-urlencoded", "Cookie": cookie}
        if origin is not None:
            headers["Origin"] = origin
        try:
            conn.request("POST", "/invite", urlencode(fields), headers)
            response = conn.getresponse()
            return response.status, response.headers, response.read()
        finally:
            conn.close()

    def cookie(self):
        status, headers, _ = self.post({"code": "invitation"})
        self.assertEqual(status, 303)
        return headers["Set-Cookie"].split(";", 1)[0]

    def test_invited_role_signs_into_fixed_account(self):
        cookie = self.cookie()
        for role in ("teacher", "student", "parent"):
            email = role + "@example.invalid"
            upstream = {"refresh_token": "refresh", "access_token": "secret", "user": {"email": email}}
            with patch.object(self.gate, "urlopen", return_value=io.BytesIO(json.dumps(upstream).encode())) as login:
                status, headers, body = self.post({"demo_role": role}, cookie)
                self.assertEqual((status, json.loads(body)), (200, {"refresh_token": "refresh"}))
                self.assertIn("no-store", headers["Cache-Control"])
                request = login.call_args.args[0]
                self.assertEqual(json.loads(request.data), {"email": email, "password": "fixture-password"})
                self.assertEqual(request.get_header("Apikey"), "fixture-anon")

    def test_rejects_invalid_requests_before_auth(self):
        cookie = self.cookie()
        with patch.object(self.gate, "urlopen") as login:
            for fields, supplied_cookie, origin, expected in [
                ({"demo_role": "parent"}, "", self.gate.site_origin, 401),
                ({"demo_role": "teacher"}, cookie + "x", self.gate.site_origin, 401),
                ({"demo_role": "student"}, cookie, "https://example.invalid", 403),
                ({"demo_role": "student"}, cookie, None, 403),
                ({"demo_role": "admin"}, cookie, self.gate.site_origin, 400),
                ({"demo_role": "parent", "email": "other"}, cookie, self.gate.site_origin, 400),
            ]:
                self.assertEqual(self.post(fields, supplied_cookie, origin)[0], expected)
            login.assert_not_called()

    def test_upstream_failure_returns_no_details(self):
        with patch.object(self.gate, "urlopen", side_effect=OSError("private upstream details")):
            status, _, body = self.post({"demo_role": "parent"}, self.cookie())
            self.assertEqual((status, body), (502, b""))


if __name__ == "__main__":
    unittest.main()
