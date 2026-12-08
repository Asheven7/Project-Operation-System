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
    def do_GET(self):
        alive = db_alive()
        body = {
            "app": "webapp-multitier",
            "path": self.path,
            "db_reachable": alive,
            "client_ip": self.headers.get("X-Real-IP", self.client_address[0]),
            "proto": self.headers.get("X-Forwarded-Proto", "http"),
            "time": datetime.datetime.now().isoformat(timespec="seconds"),
        }
        status = 503 if (self.path == "/health" and not alive) else 200
        data = json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def log_message(self, fmt, *args):
        with open(LOG_FILE, "a") as f:
            f.write("%s %s\n" % (self.log_date_time_string(), fmt % args))


if __name__ == "__main__":
    HTTPServer(("127.0.0.1", PORT), Handler).serve_forever()

