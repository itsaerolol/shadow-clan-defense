"""Serves the repo to Studio on 127.0.0.1:8771 and takes the baked leaf file back (bake.luau).

    python art/v1/scenery/save.py
"""
import http.server
from functools import partial
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
TARGET = "/src/shared/SceneryLeaves.rbxm"  # the one path that may be written


class Handler(http.server.SimpleHTTPRequestHandler):
    def do_POST(self):
        if self.path != TARGET:
            self.send_error(403)
            return
        body = self.rfile.read(int(self.headers["Content-Length"]))
        (ROOT / TARGET.lstrip("/")).write_bytes(body)
        self.send_response(204)
        self.end_headers()

    def log_message(self, *args):
        pass


http.server.ThreadingHTTPServer(("127.0.0.1", 8771), partial(Handler, directory=str(ROOT))).serve_forever()
