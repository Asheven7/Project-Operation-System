#!/usr/bin/env python3
import datetime
import json
import os
import socket
from http.server import BaseHTTPRequestHandler, HTTPServer

PORT = int(os.environ.get("APP_PORT", "8000"))
LOG_FILE = "/var/log/webapp/app.log"


def db_alive():
    try:
        with socket.create_connection(("127.0.0.1", 3306), timeout=2):
            return True
    except OSError:
        return False


class Handler(BaseHTTPRequestHandler):
    def send_json(self, status, body):
        data = json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        try:
            if not db_alive():
                self.send_json(503, {"error": "Layanan sementara tidak tersedia", "retry_after_seconds": 5})
                return
            self.send_json(200, {
                "app": "webapp-multitier",
                "path": self.path,
                "db_reachable": True,
                "client_ip": self.headers.get("X-Real-IP", self.client_address[0]),
                "proto": self.headers.get("X-Forwarded-Proto", "http"),
                "time": datetime.datetime.now().isoformat(timespec="seconds"),
            })
        except Exception:
            self.send_json(500, {"error": "Terjadi kesalahan internal"})

    def log_message(self, fmt, *args):
        with open(LOG_FILE, "a") as f:
            f.write("%s %s\n" % (self.log_date_time_string(), fmt % args))


if __name__ == "__main__":
    HTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
EOF
python3 -m py_compile app/app.py && rm -rf app/__pycache__
