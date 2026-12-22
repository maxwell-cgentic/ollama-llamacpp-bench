#!/usr/bin/env python3
"""Serves the side-by-side chat page and proxies it to both engines (stdlib only).

    python3 ui/server.py [port]
/api/ollama   -> Ollama's OpenAI-style /v1/chat/completions (model gpt-oss:120b)
/api/llamacpp -> llama-server's /v1/chat/completions (default settings)
/api/status   -> which engines are up
"""
import json, os, sys, urllib.request
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler

HERE = os.path.dirname(os.path.abspath(__file__))
PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 7860
ENGINES = {
    "ollama": ("http://127.0.0.1:11434", "/api/tags", "gpt-oss:120b"),
    "llamacpp": ("http://127.0.0.1:" + os.environ.get("LLAMA_PORT", "8080"), "/health", "gpt-oss-120b"),
}


def up(name):
    base, probe, _ = ENGINES[name]
    try:
        urllib.request.urlopen(base + probe, timeout=1.5)
        return True
    except Exception:
        return False


class H(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def send(self, code, body, ctype="application/json"):
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path == "/api/status":
            return self.send(200, json.dumps({n: up(n) for n in ENGINES}).encode())
        with open(os.path.join(HERE, "index.html"), "rb") as f:
            self.send(200, f.read(), "text/html; charset=utf-8")

    def do_POST(self):
        name = self.path.rsplit("/", 1)[-1]
        if name not in ENGINES:
            return self.send(404, b"{}")
        base, _, model = ENGINES[name]
        req = json.loads(self.rfile.read(int(self.headers.get("Content-Length", 0))) or b"{}")
        req.update(model=model, stream=True)
        if name == "llamacpp":
            req["timings_per_token"] = False
        up_req = urllib.request.Request(base + "/v1/chat/completions", json.dumps(req).encode(),
                                        {"Content-Type": "application/json"})
        try:
            resp = urllib.request.urlopen(up_req, timeout=3600)
        except Exception as e:
            return self.send(502, json.dumps({"error": f"{name} is not running ({e})"}).encode())
        self.send_response(200)
        self.send_header("Content-Type", "text/event-stream")
        self.send_header("Cache-Control", "no-cache")
        self.end_headers()
        try:
            for line in resp:
                self.wfile.write(line)
                self.wfile.flush()
        except (BrokenPipeError, ConnectionResetError):
            resp.close()  # user pressed Stop


if __name__ == "__main__":
    print(f"Chat UI: http://localhost:{PORT}")
    ThreadingHTTPServer(("127.0.0.1", PORT), H).serve_forever()
