"""Tests the parts of MHX for Android that need no phone, on this PC: python mhx/android/test.py [ISO ...] [--online]

It speaks to the app's own server like PPSSPP does, at port 27399 of this PC only."""
import http.server, json, os, shutil, socket, struct, subprocess, sys, tempfile, threading, time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "mhx"))
sys.dont_write_bytecode = True
import relay_test, sos_local
from sos_local import until
SRC = ROOT / "mhx/android/src/app/mhf1x/mhx"
PORT = 27399
failed = 0


def check(name, ok, detail=""):
    global failed
    failed += not ok
    print(("ok    " if ok else "FAIL  ") + name + (f"   {detail}" if not ok or detail else ""))


class Guest:
    def __init__(self, name, mac, game="ULUS10084", raw=None):
        self.s = socket.create_connection(("127.0.0.1", PORT), 3)
        self.s.settimeout(3)
        self.s.sendall(raw if raw is not None else b"\x01" + bytes([2, 0, 0, 0, 0, mac]) + name.encode().ljust(128, b"\0") + game.encode())

    def send(self, data): self.s.sendall(data)
    def join(self, hall): self.send(b"\x02" + hall.encode().ljust(8, b"\0"))

    def get(self):
        op = self.s.recv(1)
        if not op: return None
        size = {1: 0, 2: 138, 3: 4, 4: 14, 5: 0, 6: 6, 7: 192}[op[0]]
        data = b""
        while len(data) < size:
            part = self.s.recv(size - len(data))
            if not part: return None
            data += part
        return op[0], data

    def gone(self):
        try:
            while self.get(): pass
            return True
        except socket.timeout: return False
        except OSError: return True


def main():
    with tempfile.TemporaryDirectory() as t:
        subprocess.run([shutil.which("javac"), "-nowarn", "--release", "17", "-encoding", "utf-8", "-d", t, *map(str, (SRC / f"{n}.java" for n in "Json Game Host Relay Net Server Ini Disc Patch Sos".split())), str(ROOT / "mhx/android/test/Say.java")], check=True)
        service = sos_local.Service(Path(t) / "sos"); os.environ["MHX_SOS"] = service.url
        app = subprocess.Popen([shutil.which("java"), "-Dfile.encoding=UTF-8", "-Dstdout.encoding=UTF-8", "-cp", t, "app.mhf1x.mhx.Say"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, encoding="utf-8")

        def say(**q):
            app.stdin.write(json.dumps(q) + "\n"); app.stdin.flush()
            return json.loads(app.stdout.readline())

        for iso in [x for x in sys.argv[1:] if not x.startswith("--")]:
            folders(t, Path(iso).resolve())
        try:
            if "--folders" not in sys.argv: # only the games, to run both halves at once
                newer(say)
                flares(say, service)
                tests(say)
        finally:
            app.stdin.close()
            app.wait(10)
            service.stop()
            time.sleep(1)  # Windows lets go of its files
    print("ALL PASS" if not failed else f"{failed} FAILED")
    sys.exit(bool(failed))


def folders(t, iso):
    """Makes, replaces and deletes games in made-up folders beside the ISO's own drive, which is only read"""
    global failed
    test, out = ROOT / "mhx/android/test", Path(t) / "folders"
    subprocess.run([shutil.which("javac"), "-nowarn", "--release", "17", "-encoding", "utf-8", "-d", str(out), *map(str, (SRC / f"{n}.java" for n in "Json Game Host Relay Net Server Ini Disc Patch Files".split())),
                    str(test / "Folders.java"), *map(str, (test / "fake").rglob("*.java"))], check=True)
    version = json.loads((ROOT / "web/src/data/patch.json").read_text())["version"]
    before = ROOT / "output/MHF1X_v1.25.1.xdelta"
    with tempfile.TemporaryDirectory(dir=iso.parent / "output" if (iso.parent / "output").is_dir() else iso.parent) as work:
        failed += subprocess.run([shutil.which("java"), "-cp", str(out), "app.mhf1x.mhx.Folders", str(iso), str(ROOT / "web/public/patch/mhf1x.xdelta"), version, work, str(ROOT / "web/public/patch/options.json"), *([str(before)] if before.exists() else [])]).returncode


def flares(say, service):
    """SOS flares, against a copy of the service on this PC"""
    old = service.fire("Early"); say(do="sos-listen", on=True)
    s = until(lambda: (s := say(do="sos"))["live"] and s); f = s["flares"][0]
    check("the flares that burn already are no news", len(s["flares"]) == 1 and s["news"] == [] and (f["name"], f["where"], f["quest"], f["free"], f["rank"]) == ("Early", "Public, Hall D", 1001, 3, "high"), s)
    check("the time of a flare", abs(f["since"] / 1000 - time.time()) < 60, f["since"])
    new = service.fire("Later", hall="MHF1X201", quest=None, rank=None, free=1)["call"]["id"]
    s = until(lambda: len((s := say(do="sos"))["flares"]) == 2 and s); check("a new one comes at once, first in the list", s["flares"][0]["name"] == "Later" and s["flares"][0]["where"] == "Low Rank, Hall B" and s["news"] == [new], s)
    say(do="sos-come", id=new); until(lambda: say(do="sos")["flares"][0]["coming"] == 1); check("on the way is counted", True)
    service.ask("PUT", "/v1/calls/" + old["call"]["id"], {"free": 1, "stage": "quest"}, old["key"]); until(lambda: say(do="sos")["flares"][1]["stage"] == "quest"); check("a change is no news", say(do="sos")["news"] == [new])
    service.ask("DELETE", "/v1/calls/" + old["call"]["id"], None, old["key"]); until(lambda: len(say(do="sos")["flares"]) == 1); check("one goes out", True)
    for text in ('{"type":"call","call":{"id":"x","game":"F1","server":"a b","name":"X","free":1}}', '{"type":"call","call":{"id":"x","game":"F9","server":"socom.cc","name":"X","free":1}}', '{"type":"call"}', '{"type":"new thing"}', "pong"):
        r = say(do="sos-hear", text=text); check("nonsense changes nothing", len(r["flares"]) == 1, r)
    hunt = lambda **more: service.ask("PUT", "/v1/hunts", {"game": "F1", "server": "socom.cc", "hall": "MHPSP006", "mark": "0a1b", "by": "0a1b", "quest": 1001, "hunters": 2, "size": 4, "stage": "hall", **more})
    hunt(); x = until(lambda: say(do="sos")["hunts"])[0]; check("a quest without a flare", (x["where"], x["hunters"], x["size"], x["ends"], x["open"]) == ("Public, Hall G", 2, 4, 0, True), x)
    hunt(names=["Anna", "B\u202een"]); x = until(lambda: (x := say(do="sos")["hunts"][0])["names"] and x); check("its hunters are named, the host first", x["names"] == ["Anna", "Ben"], x)
    hunt(stage="quest", left=1790); x = until(lambda: (x := say(do="sos")["hunts"][0])["ends"] and x); check("its time runs", abs(x["ends"] / 1000 - time.time() - 1790) < 5 and x["open"], x)
    hunt(stage="quest", left=500); until(lambda: not say(do="sos")["hunts"][0]["open"]); check("nobody enters in the last ten minutes", True)
    hunt(stage="over"); until(lambda: not say(do="sos")["hunts"]); check("and it ends, without news", say(do="sos")["news"] == [new])
    say(do="sos-again"); time.sleep(.2); lost = service.fire("Third", quest=1001)["call"]["id"]
    s = until(lambda: (s := say(do="sos"))["live"] and len(s["flares"]) == 2 and s); check("back after the network changed", any(f["id"] == lost for f in s["flares"]))
    say(do="sos-listen", on=False); until(lambda: not say(do="sos")["live"]); check("stops listening", True)


def newer(say):
    """The JSON of the website that says which MHX is the newest"""
    class Site(http.server.BaseHTTPRequestHandler):
        text = ""
        def do_GET(self): self.send_response(200); self.end_headers(); self.wfile.write(Site.text.encode())
        def log_message(self, *a): pass
    site = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Site); threading.Thread(target=site.serve_forever, daemon=True).start()
    for text, newest, later in (("1.5", "1.5", False), ("1.4", "1.4", False), ("1.10", "1.10", True), ("2.0", "2.0", True), ("2.0<b>", "", None)):
        Site.text = json.dumps({"windows": {"version": "9.9"}, "android": {"version": text}})
        r = say(do="app", site=f"http://127.0.0.1:{site.server_address[1]}/", own="1.5"); check(f"MHX {text} beside 1.5", (r["newest"], r.get("later")) == (newest, later), r)
    Site.text = json.dumps({"windows": {"version": "9.9"}}); check("a website without it", say(do="app", site=f"http://127.0.0.1:{site.server_address[1]}/", own="1.5")["newest"] == "")
    site.shutdown()


def tests(say):
    # The own server
    check("opens at the given address only", say(do="host", at=["127.0.0.1"])["open"] == ["127.0.0.1"])
    a, b = Guest("Aria", 1), Guest("Finn", 2, "ULES00318")
    a.join("MHPSP000"); check("the first in a hall gets its number", a.get()[0] == 6)
    b.send(b"\x04"); m = b.get(); check("another region sees the hall", m[0] == 4 and m[1][:8] == b"MHPSP000" and b.get()[0] == 5)
    b.join("MHPSP000"); m, n = a.get(), b.get()
    check("both get the other's card", m[0] == 2 and m[1][:4] == b"Finn" and n[0] == 2 and n[1][:4] == b"Aria" and n[1][134:] == socket.inet_aton("127.0.0.1"))
    check("the number comes after the cards", b.get()[0] == 6)
    a.send(b"\x07" + b"Hello".ljust(64, b"\0")); m = b.get(); check("chat arrives with the name", m[0] == 7 and m[1][:5] == b"Hello" and m[1][64:68] == b"Aria")
    c = Guest("Mika", 3, "ULUS10391"); c.send(b"\x04"); check("another game sees no hall of this one", c.get()[0] == 5)
    c.join("ZABCDE01"); c.get()
    people = {p["name"]: p for p in say(do="people")}
    check("who is here, by game and hall", people["Aria"]["hall"] == "Public, Hall A" and people["Finn"]["game"] == "F1" and people["Mika"]["game"] == "FU", people)
    p = Guest("Noor", 4); p.join("ZABCDE01"); p.get(); check("a private code is not shown", [x["hall"] for x in say(do="people") if x["name"] == "Noor"] == ["Private hall"])
    q = say(do="ask", host="127.0.0.1", game="F1"); halls = q["halls"]["F1"]
    check("asks a server that publishes nothing", q["ok"] and {"name": "Public, Hall A", "count": 2, "hunters": ["Aria", "Finn"]} in halls and any(h["name"] is None and not h["hunters"] for h in halls), halls)
    for g in (a, b):
        while True:
            m = g.get()
            if m[0] == 3: break
    b.s.close(); check("leaving is told", a.get()[0] == 3)
    for name, raw in (("a wrong first message", b"\x09" * 144), ("no name", b"\x01" + b"\x02" * 6 + b"\0" * 128 + b"ULUS10084"), ("a wrong game", b"\x01" + b"\x02" * 6 + b"X".ljust(128, b"\0") + b"../etc/xx")):
        check(f"{name} is thrown out", Guest("", 9, raw=raw).gone())
    g = Guest("Loud", 7); g.send(b"\x00" * 200); check("too many messages are thrown out", g.gone())
    g = Guest("Odd", 8); g.send(b"\x02../../..".ljust(9, b"\0")); check("a hall with signs is thrown out", g.gone())
    many = [Guest(f"G{i}", 20 + i) for i in range(8)]; time.sleep(.3)
    check("at most six of one device", len(say(do="people")) <= 6, len(say(do="people")))
    for g in many + [a, c, p]: g.s.close()
    time.sleep(.3); check("nobody is left", say(do="people") == [])
    relay_test.run(PORT, check)
    say(do="host", at=[]); check("opens again at once", say(do="host", at=["127.0.0.1"])["open"] == ["127.0.0.1"])
    say(do="host", at=[])
    try: Guest("Late", 1); check("closed", False)
    except OSError: check("closed", True)

    # What others publish
    r = say(do="report", text=json.dumps({"games": [{"name": "Whatever", "game_ids": ["ULJM05500"], "groups": [{"name": "MHP2Q004", "usercount": "2", "users": [{"name": "A<b>"}, {"name": ""}]}]}, {"name": "Another", "groups": [{"name": "X", "usercount": 3}]}]}))
    check("reads a JSON report", r == {"FU": [{"name": "Hall 5", "count": 2, "hunters": ["A<b>", "?"]}]}, r)
    r = say(do="report", text='<?xml version="1.0"?><prometheus usercount="1"><game name="Monster Hunter Freedom"><group name="ZABCDE03" usercount="1"><user>Secret</user></group></game></prometheus>')
    check("reads an XML report, private stays private", r == {"F1": [{"name": None, "count": 1, "hunters": []}]}, r)
    check("refuses XML with entities", "error" in say(do="report", text='<!DOCTYPE a [<!ENTITY b "c">]><prometheus/>'))
    check("refuses what is no report", "error" in say(do="report", text="<html/>") and "error" in say(do="report", text="[" * 5000))
    r = say(do="list", text=json.dumps({"servers": [{"host": "a.example.com", "status_xml": "https://a.example.com/s"}, {"host": "x y"}, {"host": "b.example.com", "hidden": True}, {"host": "c.example.com", "status_data_json": "file:///etc/hosts"}]}))
    check("takes only proper servers", r == [{"host": "a.example.com", "report": "https://a.example.com/s"}, {"host": "c.example.com", "report": ""}], r)

    # PPSSPP's settings
    ini = "\ufeff[General]\r\nFirstRun = False\r\n[SystemParam]\r\nNickName = PPSSPP\r\n[Network]\r\nEnableWlan = False\r\nproAdhocServer = socom.cc\r\nAdhocServerRelayMode = 1\r\nRelayAdhocServerList = socom.cc,192.168.1.5\r\nproAdhocServerList = localhost\r\n[Sound]\r\nEnable = True\r\n"
    r = say(do="ini", text=ini, name="Aria", server="192.168.1.5", hunts="DIRECT", general=True)
    want = ini.replace("= PPSSPP", "= Aria").replace("EnableWlan = False", "EnableAdhocServer = False\r\nEnableWlan = True").replace("Server = socom.cc", "Server = 192.168.1.5").replace("Mode = 1", "Mode = 0").replace("socom.cc,192.168.1.5", "socom.cc").replace("List = localhost", "List = 192.168.1.5,localhost")
    lines = lambda x: sorted(x.split("\r\n"))
    check("changes only name and server", lines(r) == lines(want) and r.index("[Sound]") > r.index("proAdhocServerList"), r if lines(r) != lines(want) else "")
    check("a second time changes nothing", say(do="ini", text=r, name="Aria", server="192.168.1.5", hunts="DIRECT", general=True) == r)
    r = say(do="ini", text=ini, name="Aria", server="socom.cc", hunts="AS_LISTED", general=True)
    check("a public server keeps its relay", "RelayMode = 1" in r and "socom.cc,192.168.1.5" in r)
    r = say(do="ini", text=ini.replace("List = localhost", "List = localhost,192.168.1.5").replace("socom.cc,192.168.1.5", "socom.cc"), name="Aria", server="192.168.1.5", hunts="RELAY", general=True)
    check("a server with a relay", "RelayAdhocServerList = 192.168.1.5,socom.cc" in r and "proAdhocServerList = localhost\r" in r and "RelayMode = 0" in r and "AdhocUseUdp = False" in r, "" if "AdhocUseUdp = False" in r else ascii(r))
    check("and back, when it has none", (lambda b: "RelayAdhocServerList = socom.cc\r" in b and "proAdhocServerList = 192.168.1.5,localhost" in b)(say(do="ini", text=r, name="Aria", server="192.168.1.5", hunts="DIRECT", general=True)))
    check("an empty file works", "[Network]" in say(do="ini", text="", name="Aria", server="socom.cc", hunts="AS_LISTED", general=False))

    for iso in [x for x in sys.argv[1:] if not x.startswith("--")]:
        r = say(do="disc", file=iso); check(Path(iso).name, r.get("id", "")[:2] == "UL" and r["icon"] > 0 and r["patched"] is None, r)
    r = say(do="disc", file=str(ROOT / "README.md")); check("a file that is no disc", "error" in r)
    if "--online" in sys.argv:
        r = say(do="public"); check("public servers", sum(s["ms"] >= 0 for s in r) > 1 and any(s["report"] for s in r), json.dumps(r))


if __name__ == "__main__":
    main()
