import json, sys
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import urlparse, parse_qs
state = {"inprogress": True, "posts": 0}
class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def _send(self, code, obj):
        b = json.dumps(obj).encode(); self.send_response(code)
        self.send_header("Content-Type","application/json"); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def _auth(self):
        ok = self.headers.get("X-CleverTap-Account-Id")=="TEST-ACCOUNT-ID" and self.headers.get("X-CleverTap-Passcode")=="TEST-PASSCODE"
        if not ok: self._send(401, {"status":"fail","error":"Invalid credentials","code":401})
        return ok
    def do_POST(self):
        sys.stderr.write("POST %s body=%s\n" % (self.path, self.rfile.read(int(self.headers.get("Content-Length",0))).decode()))
        if self._auth():
            state["posts"] += 1
            self._send(200, {"status":"success","cursor":"ZyZjfw%2FAbc1"})
    def do_GET(self):
        q = parse_qs(urlparse(self.path).query); cur = q.get("cursor",[""])[0]
        sys.stderr.write("GET %s\n" % urlparse(self.path).query)
        if not self._auth(): return
        if cur=="ZyZjfw/Abc1" and state["inprogress"]:
            state["inprogress"]=False; return self._send(202, {"status":"fail","error":"Request still in progress, please retry later","code":2})
        if cur=="ZyZjfw/Abc1": return self._send(200, {"status":"success","next_cursor":"ZyZjfw%2FAbc2","records":[
            {"ts":20240101120000,"profile":{"objectId":"u1","email":"a@x.com","platform":"Web"},"event_props":{"plan":"pro","n":3}},
            {"ts":20240101120001,"profile":{"objectId":"u2","email":"b@x.com","platform":"iOS"},"event_props":{"plan":"free"}}]})
        if cur=="ZyZjfw/Abc2":
            extra = [{"ts":20240102090500,"profile":{"objectId":"u4","email":"d@x.com","platform":"Web"},"event_props":{"plan":"new"}}] if state["posts"] >= 3 else []
            if state["posts"] >= 9: extra.append({"ts":20240103100000,"profile":{"objectId":"u5","email":"e@x.com","platform":"iOS"},"event_props":{"plan":"late"}})
            return self._send(200, {"status":"success","records":extra + [
            {"ts":20240102090000,"profile":{"objectId":"u3","email":"c@x.com","platform":"Android"},"event_props":{"plan":"pro"}}]})
        self._send(400, {"status":"fail","error":"Invalid cursor","code":4004})
HTTPServer(("127.0.0.1", 8099), H).serve_forever()
