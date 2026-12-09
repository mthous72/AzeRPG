"""A fake OpenRouter chat-completions server for release recovery smoke runs.

It needs only the standard library, so it can run next to a released backend or
on a laptop that an Android device can reach. It never calls the real
OpenRouter and never logs request bodies or keys.

The API key picks the behaviour, so a tester switches scenario by changing the
key in the app's OpenRouter settings:

    sk-smoke-<scenario>-<anything>

| Scenario     | Behaviour                                                      |
|--------------|----------------------------------------------------------------|
| ok           | Streams a short reply.                                         |
| auth         | 401, with a body that quotes the key and the prompt.           |
| payment      | 402.                                                           |
| rate_limit   | 429 on every request.                                          |
| unavailable  | 503 on every request.                                          |
| timeout      | Waits longer than the backend's timeout before answering.      |
| malformed    | Sends a stream event that is not JSON.                         |
| disconnect   | Sends part of the reply, then drops the connection.            |
| cut          | Sends part of the reply, then finishes with "length".          |
| flaky        | 503 on the first request for this key, then a normal reply.    |
| hang         | Sends part of the reply, then holds the connection open.       |

Any other key streams the normal reply.

Run it on its own with:

    python tools/fake_openrouter.py --port 8765

then point the backend at it with
``AZERPG_OPENROUTER_BASE_URL=http://<host>:8765/api/v1``.
"""

import argparse
import json
import re
import threading
import time
from collections import Counter
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from typing import Any

REPLY = ("The harbour bell ", "rings twice, ", "and the gate opens.")
_SCENARIO = re.compile(r"Bearer sk-smoke-([a-z_]+)")


def scenario_for(authorization: str | None) -> str:
    match = _SCENARIO.match(authorization or "")
    return match.group(1) if match else "ok"


class FakeOpenRouter(ThreadingHTTPServer):
    """The server, with per-key request counts for assertions."""

    daemon_threads = True

    def __init__(self, address: tuple[str, int], *, slow_seconds: float = 3.0) -> None:
        super().__init__(address, _Handler)
        self.slow_seconds = slow_seconds
        self.requests: Counter[str] = Counter()
        self._keys: Counter[str] = Counter()
        self._lock = threading.Lock()
        self.release_hang = threading.Event()

    def handle_error(self, request: object, client_address: object) -> None:
        """The backend drops connections on purpose (timeouts, restarts): ignore it."""

    @property
    def base_url(self) -> str:
        host, port = self.server_address[:2]
        return f"http://{host!s}:{port}/api/v1"

    def count(self, scenario: str, key: str) -> int:
        """Record a request and return how many this key has made, this one included."""
        with self._lock:
            self.requests[scenario] += 1
            self._keys[key] += 1
            return self._keys[key]


class _Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    server: FakeOpenRouter

    def log_message(self, format: str, *args: Any) -> None:
        """Stay quiet: request lines are harmless, but keep the output clean."""

    def do_GET(self) -> None:
        if self.path == "/_smoke/requests":
            self._json(200, dict(self.server.requests))
        else:
            self._json(404, {"error": {"message": "not found"}})

    def do_POST(self) -> None:
        length = int(self.headers.get("Content-Length") or 0)
        body = json.loads(self.rfile.read(length) or b"{}")
        if self.path != "/api/v1/chat/completions":
            self._json(404, {"error": {"message": "not found"}})
            return
        authorization = self.headers.get("Authorization", "")
        scenario = scenario_for(authorization)
        attempt = self.server.count(scenario, authorization)
        prompt = " ".join(str(m.get("content", "")) for m in body.get("messages", []))

        if scenario == "auth":
            # Real providers sometimes quote what they were sent. The backend
            # must never pass this body on.
            self._json(401, {"error": {"message": f"Invalid key {authorization} for {prompt}"}})
        elif scenario == "payment":
            self._json(402, {"error": {"message": "Insufficient credits"}})
        elif scenario == "rate_limit":
            self._json(429, {"error": {"message": "Rate limited"}})
        elif scenario == "unavailable" or (scenario == "flaky" and attempt == 1):
            self._json(503, {"error": {"message": "Upstream unavailable"}})
        elif scenario == "timeout":
            time.sleep(self.server.slow_seconds)
            self._json(504, {"error": {"message": "too late"}})
        elif scenario == "malformed":
            self._stream([b"data: {this is not json\n\n"])
        elif scenario == "disconnect":
            self._stream([_delta(REPLY[0])], finish=False)
        elif scenario == "cut":
            self._stream([_delta(REPLY[0]), _delta(REPLY[1], "length"), b"data: [DONE]\n\n"])
        elif scenario == "hang":
            self._stream([_delta(REPLY[0])], finish=False, hold=True)
        else:
            self._stream([
                _delta(REPLY[0]),
                _delta(REPLY[1]),
                _delta(REPLY[2], "stop"),
                b"data: [DONE]\n\n",
            ])

    def _json(self, status: int, payload: object) -> None:
        data = json.dumps(payload).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def _stream(self, events: list[bytes], *, finish: bool = True, hold: bool = False) -> None:
        self.send_response(200)
        self.send_header("Content-Type", "text/event-stream")
        self.send_header("Transfer-Encoding", "chunked")
        self.end_headers()
        for event in events:
            self.wfile.write(f"{len(event):x}\r\n".encode() + event + b"\r\n")
            self.wfile.flush()
        if hold:
            self.server.release_hang.wait(60)
        if finish:
            self.wfile.write(b"0\r\n\r\n")
        # Without the final empty chunk, closing the socket is a broken
        # transfer, not a normal end of stream.
        self.close_connection = True


def _delta(text: str, finish_reason: str | None = None) -> bytes:
    choice: dict[str, Any] = {"delta": {"content": text}}
    if finish_reason:
        choice["finish_reason"] = finish_reason
    return f"data: {json.dumps({'choices': [choice]})}\n\n".encode()


def start(host: str = "127.0.0.1", port: int = 0, *, slow_seconds: float = 3.0) -> FakeOpenRouter:
    """Start the server on a background thread and return it."""
    server = FakeOpenRouter((host, port), slow_seconds=slow_seconds)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--slow-seconds", type=float, default=45.0,
                        help="How long the timeout scenario waits (default 45).")
    args = parser.parse_args()
    server = FakeOpenRouter((args.host, args.port), slow_seconds=args.slow_seconds)
    print(f"Fake OpenRouter at {server.base_url}  (key picks the scenario: sk-smoke-<scenario>-x)")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
