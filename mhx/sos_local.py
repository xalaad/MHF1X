"""A copy of the SOS service on this PC for the tests of both apps. Needs `npm install` in sos/."""
import json, os, subprocess, time, urllib.error, urllib.request
from pathlib import Path
import quests

SOS = Path(__file__).resolve().parents[1] / "sos"
QUEST = next(q for q in quests.quests() if q["id"] == 1001)

class Service:
    def __init__(self, folder, port=27483):
        self.url = f"http://127.0.0.1:{port}"
        try: self.ask("GET", "/v1/calls"); raise SystemExit(f"Something answers on port {port} already.")
        except (urllib.error.URLError, OSError): pass
        self.run = subprocess.Popen(["node", str(SOS / "node_modules/wrangler/bin/wrangler.js"), "dev", "--port", str(port), "--ip", "127.0.0.1", "--persist-to", str(folder), "--show-interactive-dev-session=false"],
                                    cwd=SOS, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, env={**os.environ, "WRANGLER_SEND_METRICS": "false"})
        for _ in range(120):
            try: self.ask("GET", "/v1/calls"); return
            except (urllib.error.URLError, OSError): time.sleep(.25)
        self.stop(); raise SystemExit("The local SOS service did not start.")
    def ask(self, how, path, body=None, key=None):
        r = urllib.request.Request(self.url + path, None if body is None else json.dumps(body).encode(), {"Content-Type": "application/json", **({"Authorization": "Bearer " + key} if key else {})}, method=how)
        with urllib.request.urlopen(r, timeout=5) as a: return json.loads(a.read() or b"null")
    def fire(self, name, **more): return self.ask("POST", "/v1/calls", {"game": "F1", "server": "socom.cc", "hall": "MHPSP003", "quest": 1001, "rank": "high", "free": 3, "name": name, **more})
    def calls(self): return self.ask("GET", "/v1/calls")["calls"]
    def stop(self):
        subprocess.run(["taskkill", "/PID", str(self.run.pid), "/T", "/F"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

def until(what, seconds=15):
    end = time.time() + seconds
    while time.time() < end:
        if (got := what()): return got
        time.sleep(.1)
    raise AssertionError("waited in vain")
