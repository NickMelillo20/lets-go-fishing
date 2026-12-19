"""Live view of the rabbit crew. Run: python tools/rabbit-view/server.py, then open http://localhost:8787

Reads the agents' own Claude Code logs on this computer (read-only) and serves them to this computer only.
"""
import json
import re
import sys
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
LOGS = Path.home() / ".claude" / "projects" / re.sub(r"[^A-Za-z0-9]", "-", str(REPO))
PORT = 8787
QUIET = 180  # seconds without a log line before an unfinished rabbit counts as resting


def last_action(log):
    """Newest tool call in a log, as a short safe label (file names and descriptions, never contents)."""
    with log.open("rb") as f:
        f.seek(max(0, log.stat().st_size - 200_000))
        lines = f.read().decode("utf-8", "ignore").splitlines()
    for line in reversed(lines):
        if '"tool_use"' not in line:
            continue
        try:
            content = json.loads(line)["message"]["content"]
        except (ValueError, KeyError, TypeError):
            continue  # cut-off first line, or not a message
        for block in reversed(content if isinstance(content, list) else []):
            if block.get("type") == "tool_use":
                return label(block["name"], block.get("input") or {})
    return ""


PLAIN = {"Bash": "Running a command", "PowerShell": "Running a command", "Read": "Reading", "Edit": "Editing",
         "Write": "Writing", "Grep": "Searching the code", "Glob": "Looking for files",
         "screen_capture": "Taking a screenshot of the game", "execute_luau": "Testing in Studio"}


def label(tool, args):
    tool = tool.split("__")[-1]
    tool = PLAIN.get(tool, tool)
    path = args.get("file_path") or args.get("path")
    if path and tool in ("Reading", "Editing", "Writing"):
        return f"{tool} {re.split(r'[\\/]', str(path))[-1]}"
    return str(args.get("description") or tool.replace("_", " "))[:90]


def state():
    now = time.time()
    crew = {p.stem: {"name": p.stem, "working": 0, "jobs": 0} for p in (REPO / ".claude" / "agents").glob("*.md")}

    def add(name, log, job, finished):
        r, seen = crew[name], log.stat().st_mtime
        working = not finished and now - seen < QUIET
        r["jobs"] += 1
        r["working"] += working
        # a working log beats a resting one, then the newest wins
        if (working, seen) > r.get("rank", (False, 0)):
            r.update(rank=(working, seen), log=log, job=job, ago=int(now - seen))

    for meta in LOGS.glob("*/subagents/agent-*.meta.json"):
        log = meta.with_name(meta.name.replace(".meta.json", ".jsonl"))
        try:
            info = json.loads(meta.read_text("utf-8"))
        except (OSError, ValueError):
            continue  # being written right now; the next poll gets it
        if info.get("agentType") in crew and log.exists():
            job = re.sub(r"^[\w-]+-rabbit:\s*", "", info.get("description", ""))
            add(info["agentType"], log, job, info.get("finished"))
    main = max(LOGS.glob("*.jsonl"), key=lambda p: p.stat().st_mtime, default=None)
    if main and "bigwabbit" in crew:
        add("bigwabbit", main, "Leading the crew", False)

    for r in crew.values():
        r.pop("rank", None)
        log = r.pop("log", None)
        r["action"] = last_action(log) if log and r["working"] else ""
    return sorted(crew.values(), key=lambda r: (r["name"] != "bigwabbit", r["name"]))


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/state":
            body, kind = json.dumps(state()).encode(), "application/json"
        elif self.path == "/":
            body, kind = (HERE / "index.html").read_bytes(), "text/html; charset=utf-8"
        else:
            self.send_error(404)
            return
        self.send_response(200)
        self.send_header("Content-Type", kind)
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *_):
        pass


if __name__ == "__main__":
    if "--check" in sys.argv:
        crew = state()
        assert any(r["name"] == "bigwabbit" for r in crew)
        assert label("Edit", {"file_path": r"C:\a\b.luau"}) == "Editing b.luau"
        print(json.dumps(crew, indent=1))
    else:
        print(f"Rabbit view: http://localhost:{PORT}", flush=True)
        ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
