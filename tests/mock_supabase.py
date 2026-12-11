#!/usr/bin/env python3
"""A tiny stand-in for Supabase's REST API (PostgREST), enough for tests/OnlineTest.

    python3 tests/mock_supabase.py 8765

Knows the table daily_runs with filters eq/lt, order, limit, the
"Prefer: count=exact" header and upserts that keep each player's best time.
"""
import json, sys, time
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import urlparse, parse_qsl

DAY = time.strftime("%Y-%m-%d", time.gmtime())
ROWS = [
    {"day": DAY, "player_id": "a" * 32, "name": "Rask", "time_ms": 21500, "created_at": 1},
    {"day": DAY, "player_id": "b" * 32, "name": "Treig", "time_ms": 58900, "created_at": 2},
    {"day": DAY, "player_id": "c" * 32, "name": "Midt", "time_ms": 33000, "created_at": 3},
    {"day": "2000-01-01", "player_id": "d" * 32, "name": "Gammel", "time_ms": 4000, "created_at": 4},
]


class H(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def _auth(self):
        if self.headers.get("apikey") != "test-key":
            self.send_response(401)
            self.end_headers()
            return False
        return True

    def do_GET(self):
        if not self._auth():
            return
        u = urlparse(self.path)
        rows = list(ROWS)
        order, limit, select = None, None, None
        for k, v in parse_qsl(u.query):
            if k == "select":
                select = v.split(",")
            elif k == "order":
                order = v
            elif k == "limit":
                limit = int(v)
            else:
                op, val = v.split(".", 1)
                if op == "eq":
                    rows = [r for r in rows if str(r[k]) == val]
                elif op == "lt":
                    rows = [r for r in rows if r[k] < int(val)]
        total = len(rows)
        if order:
            for part in reversed(order.split(",")):
                col, d = part.split(".")
                rows.sort(key=lambda r: r[col], reverse=(d == "desc"))
        if limit is not None:
            rows = rows[:limit]
        if select:
            rows = [{c: r[c] for c in select} for r in rows]
        body = json.dumps(rows).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        if "count=exact" in (self.headers.get("Prefer") or ""):
            self.send_header("Content-Range", "0-%d/%d" % (max(len(rows) - 1, 0), total))
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self):
        if not self._auth():
            return
        data = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        ok = 3000 <= data["time_ms"] <= 60000
        if ok:
            old = next((r for r in ROWS if r["day"] == data["day"] and r["player_id"] == data["player_id"]), None)
            if old is None:
                data["created_at"] = time.time()
                ROWS.append(data)
            else:  # the trigger in supabase_setup.sql keeps the best time
                old["name"] = data["name"]
                old["time_ms"] = min(old["time_ms"], data["time_ms"])
        self.send_response(201 if ok else 400)
        self.send_header("Content-Length", "0")
        self.end_headers()


if __name__ == "__main__":
    HTTPServer(("127.0.0.1", int(sys.argv[1]) if len(sys.argv) > 1 else 8765), H).serve_forever()
