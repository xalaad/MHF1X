"""Tests MHX without its window, on a made-up PPSSPP folder and port 27399. python mhx/windows/test.py EMPTY_FOLDER [--online] [--wifi] [--iso ORIGINAL]"""
import hashlib, http.server, json, os, shutil, socket, struct, subprocess, sys, threading, time, zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "mhx"))
sys.dont_write_bytecode = True
import relay_test, sos_local
from sos_local import until
here = Path(sys.argv[1]).resolve()
system = here / "ppsspp/memstick/PSP/SYSTEM"
system.mkdir(parents=True)
(here / "isos").mkdir()

def iso(code):
    """A disc with UMD_DATA.BIN in its first folder and a picture in PSP_GAME."""
    def record(name, at, size): return bytes([33 + len(name) + (len(name) + 1) % 2, 0]) + struct.pack("<I", at) + struct.pack(">I", at) + struct.pack("<I", size) + struct.pack(">I", size) + bytes(14) + bytes([len(name)]) + name + bytes((len(name) + 1) % 2)
    def fill(b): return b.ljust(2048, b"\0")
    umd, icon = f"{code}|0123456789ABCDEF|0001|G".encode(), b"\x89PNG" + b"i" * 3000
    top = b"\1CD001\1".ljust(156, b"\0") + record(b"\0", 18, 2048)
    root = record(b"\0", 18, 2048) + record(b"\1", 18, 2048) + record(b"PSP_GAME", 19, 2048) + record(b"UMD_DATA.BIN;1", 20, len(umd))
    return bytes(16 * 2048) + fill(top) + bytes(2048) + fill(root) + fill(record(b"\0", 19, 2048) + record(b"ICON0.PNG", 21, len(icon))) + fill(umd) + icon.ljust(4096, b"\0")

def cso(raw):
    blocks, at, index = [], 24 + 4 * (len(raw) // 2048 + 1), []
    for i in range(0, len(raw), 2048):
        z = zlib.compressobj(9, zlib.DEFLATED, -15); p = z.compress(raw[i:i + 2048]) + z.flush(); index.append(at); blocks.append(p); at += len(p)
    return struct.pack("<4sIQIBBH", b"CISO", 24, len(raw), 2048, 1, 0, 0) + struct.pack(f"<{len(index) + 1}I", *index, at) + b"".join(blocks)

mod = here / "isos/MHF1X_v9.8.7.iso"; mod.write_bytes(iso("ULUS-10084"))
(here / "isos/packed.cso").write_bytes(cso(iso("ULES-01213"))); (here / "isos/third.iso").write_bytes(iso("ULJM-05800"))
(here / "isos/other.iso").write_bytes(iso("ULUS-10000")); (here / "isos/broken.iso").write_bytes(b"x"); (here / "isos/broken.cso").write_bytes(b"CISO" + b"\xff" * 300)
with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s: s.connect(("192.0.2.1", 9)); PC = s.getsockname()[0]   # sends nothing
INI = ("\ufeff[General]\r\nFirstRun = False\r\nNickNameLike = no\r\n[SystemParam]\r\nNickName = Old\r\nLanguage = 1\r\n[Network]\r\nEnableWlan = False\r\nEnableAdhocServer = True\r\nproAdhocServer = 192.168.1.3\r\n"
       f"proAdhocServerList = a,b\r\nRelayAdhocServerList = 10.9.9.9,{PC},x\r\nAdhocServerRelayMode = 1\r\n[Recent]\r\nFileName0 = {here.as_posix()}/gone.iso\r\nFileName1 = {mod.as_posix()}\r\n[Last]\r\nName = Čeněk\r\n")
ini = system / "ppsspp.ini"; ini.write_bytes(INI.encode())
own = system / "ULUS10084_ppsspp.ini"; own.write_bytes(b"[Graphics]\nScale = 2\n")
subprocess.run([sys.executable, str(ROOT / "mhx/windows/build.py"), "--test", str(here)], check=True)
# in place of PPSSPP: a program that writes down what it was started with
(here / "fake.cs").write_text('class F{static void Main(string[] a){System.IO.File.WriteAllLines(System.AppDomain.CurrentDomain.BaseDirectory+"started.txt",a);}}')
subprocess.run([r"C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe", "/nologo", f"/out:{here / 'ppsspp/PPSSPPWindows64.exe'}", str(here / "fake.cs")], check=True)

service = sos_local.Service(here / "sos"); os.environ["MHX_SOS"] = service.url
def start(): return subprocess.Popen([str(here / "MHX.exe")], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, encoding="utf-8")
program = start()
def say(do, **what):
    program.stdin.write(json.dumps({"do": do, **what}) + "\n"); program.stdin.flush()
    return json.loads(program.stdout.readline())

class Guest:
    def __init__(self, name=b"Anna", mac=None, game=b"ULUS10084", ip="127.0.0.1", me="127.0.0.9"):
        self.s = socket.socket(); self.s.settimeout(3); self.s.bind((me, 0)); self.s.connect((ip, 27399))
        self.mac = mac or b"\x02" + name[:5].ljust(5, b"\1")
        if name: self.s.sendall(b"\1" + self.mac + name.ljust(128, b"\0") + game)
    def get(self, n):
        b = b""
        while len(b) < n:
            d = self.s.recv(n - len(b))
            if not d: return b
            b += d
        return b
    def gone(self):
        try:
            while self.s.recv(4096): pass       # what was sent before the end
            return True
        except ConnectionError: return True
        except TimeoutError: return False
    def list(self):
        self.s.sendall(b"\4"); found = []
        while (op := self.get(1)) == b"\4": found.append(self.get(14)[:8])
        assert op == b"\5"; return found

def settings():
    s = say("state"); print({k: v for k, v in s.items() if k not in ("games",)})
    assert Path(s["ini"]) == ini and Path(s["program"]) == here / "ppsspp/PPSSPPWindows64.exe" and s["best"] == PC and not s["hosting"] and s["open"] == []
    assert sorted((Path(g["file"]).name, g["game"], g["id"], g["mod"], g["region"]) for g in s["games"]) == [("MHF1X_v9.8.7.iso", "F1", "ULUS10084", "MHF1X 9.8.7", "USA"), ("packed.cso", "FU", "ULES01213", "", "Europe"), ("third.iso", "P3", "ULJM05800", "", "Japan")]
    assert {Path(g["file"]).name: (g["icon"], g["cover"]) for g in s["games"]} == {n: (3004, -1) for n in ("MHF1X_v9.8.7.iso", "packed.cso", "third.iso")}
    assert say("get", game="F1", section="SystemParam", key="NickName")["value"] == "Old"
    # What makes no sense is refused, and nothing is written
    for name, server in (("a b", "socom.cc"), ("ab", "socom.cc"), ("Abc", ""), ("Abc", "x\r\n[Evil]"), ("Abc\nX = 1", "socom.cc"), ("Abc\n", "socom.cc"), ("Abc", "socom.cc\n"), ("Abc", "localhost")):
        assert say("save", game="F1", name=name, server=server).get("kind") == "Problem", (name, server)
    assert ini.read_bytes() == INI.encode() and not list(system.glob("*.before-mhx"))
    assert say("save", game="F1", name="New_1", server="socom.cc") == {"server": "socom.cc"}
    want = INI.replace("NickName = Old", "NickName = New_1").replace("EnableWlan = False", "EnableWlan = True").replace("EnableAdhocServer = True", "EnableAdhocServer = False").replace("192.168.1.3", "socom.cc")
    assert ini.read_bytes().decode() == want and (system / "ppsspp.ini.before-mhx").read_bytes() == INI.encode()
    text = own.read_text(); assert text.startswith("[Graphics]\nScale = 2\n") and "proAdhocServer = socom.cc" in text and text.count("[Network]") == 1
    # Another game leaves the own settings of this one alone
    was = own.read_bytes(); say("save", game="FU", name="Unite", server="psi-hate.com"); assert own.read_bytes() == was and say("get", game="F1", section="Network", key="proAdhocServer")["value"] == "socom.cc" and say("get", game="FU", section="Network", key="proAdhocServer")["value"] == "psi-hate.com"
    # The own server: the PC's address, never localhost, and through its relay
    assert say("save", game="F1", name="New_1", server="this-pc") == {"server": PC}
    now = ini.read_bytes().decode(); assert f"\r\nproAdhocServer = {PC}\r\n" in now and f"\r\nproAdhocServerList = a,b\r\nRelayAdhocServerList = 10.9.9.9,{PC},x\r\nAdhocServerRelayMode = 0\r\n" in now, now
    s = say("state"); assert s["hosting"] and PC in s["open"], s
    assert (system / "ppsspp.ini.before-mhx").read_bytes() == INI.encode() and not list(system.glob("*.new"))
    say("start", file=str(mod)); time.sleep(1.5); assert (here / "ppsspp/started.txt").read_text(encoding="utf-8-sig").splitlines() == [str(mod)]
    # A network can be switched off by hand, and the port may be taken
    net = next(n for n in s["networks"] if PC in n["addresses"]); assert PC not in say("network", id=net["id"], on="no")["open"] and PC in say("network", id=net["id"], on="yes")["open"]
    assert say("host", on="no")["open"] == []
    taken = socket.socket(); taken.bind((PC, 27399)); taken.listen(1); full = say("host", on="yes"); assert PC not in full["open"] and "Another server" in full["problems"][PC], full
    taken.close(); assert PC in say("host", on="yes")["open"]; say("host", on="no"); print("settings fine")

def firewall():
    for rules, opens in (("", False), ("yes 4 6", False), ("yes 2147483647 6 27312", False), ("yes 2147483647 6 27312-27313", True), ("yes 4 6;yes 2 256", True), ("yes 2147483647 6", True), ("yes 2147483647 6;no 2 6", False), ("yes 6 17", False)):
        f = say("firewall", rules=rules); assert f["opens"] == opens, (rules, f)
    assert "MHX" in f["real"], f; print("firewall fine", f["real"])

def wifi():
    """Opens the PC's own Wi-Fi for some seconds"""
    w = say("wifi", on="yes"); print("wifi", {k: v for k, v in w.items() if k != "password"}); assert w["on"] and w["address"] and w["address"] in w["open"] and len(w["password"]) == 10 and w["name"].startswith("MHX-"), w
    again = say("wifi", on="no"); assert not again["on"] and not again["address"] and w["address"] not in again["open"], again
    say("host", on="no"); print("wifi fine")

def hosting():
    two = say("use", at="127.0.0.1/255.0.0.0 127.0.0.2/255.0.0.0"); assert sorted(two["open"]) == ["127.0.0.1", "127.0.0.2"] and not two["problems"], two
    a, b, c, d = Guest(b"Anna"), Guest("Čeněk".encode(), me="127.0.0.8", ip="127.0.0.2"), Guest(b"Unite", game=b"ULES01213"), Guest(b"Paris", game=b"ULES00318", me="127.0.0.7")
    assert a.list() == []
    a.s.sendall(b"\2MHPSP003"); first = a.get(7); assert first[0] == 6 and first[1] & 3 == 2
    assert b.list() == [b"MHPSP003"] and d.list() == [b"MHPSP003"] and c.list() == [], "a game sees its own halls, whatever its region"
    b.s.sendall(b"\2MHPSP003"); card = b.get(139); assert card[0] == 2 and card[1:6] == b"Anna\0" and card[129:135] == a.mac and card[135:] == socket.inet_aton("127.0.0.9")
    assert b.get(7) == first and a.get(139)[1:8] == "Čeněk".encode()
    # The game on this very PC: the others get the address they reached the PC at
    home = Guest(b"Home", me="127.0.0.1", ip="127.0.0.1"); home.s.sendall(b"\2MHPSP003"); home.get(139 * 2 + 7)
    assert a.get(139)[135:] == socket.inet_aton("127.0.0.1") and b.get(139)[135:] == socket.inet_aton("127.0.0.2")
    home.s.close(); assert a.get(5) == b"\3" + socket.inet_aton("127.0.0.1") and b.get(5) == b"\3" + socket.inet_aton("127.0.0.2")
    b.s.sendall(b"\0" + b"\7" + b"Hi".ljust(64, b"\xff")); chat = a.get(193); assert chat[:3] == b"\7Hi" and chat[64] == 0 and chat[65:72] == "Čeněk".encode()
    twin = Guest(b"Twin", mac=a.mac, me="127.0.0.6"); time.sleep(.2)
    people = {p["name"]: (p["hall"], p["twin"]) for p in say("state")["people"]}; assert people == {"Anna": ("Public, Hall D", True), "Čeněk": ("Public, Hall D", False), "Unite": ("Choosing a hall", False), "Paris": ("Choosing a hall", False), "Twin": ("Choosing a hall", True)}, people
    # Asking it like any other server: the visitor is nobody, and private halls keep their code
    d.s.sendall(b"\2ZABCDE01"); d.get(7)
    look = say("ask", host="127.0.0.1", game="F1", port="27399"); assert look["ok"] and look["server"]["halls"]["F1"] == [{"name": "Public, Hall D", "count": 2, "hunters": ["Anna", "Čeněk"]}, {"name": None, "count": 1, "hunters": []}], look
    for g in (a, b): g.get(139 + 5)      # the visitor came and went
    b.s.close(); assert a.get(5) == b"\3" + socket.inet_aton("127.0.0.8")
    a.s.sendall(b"\3"); assert a.list() == [b"ZABCDE01"], "an empty hall is gone"
    for g in (b, c, d, twin): g.s.close()
    # Nonsense ends only the connection that sent it
    for bad in (dict(name=b""), dict(game=b"ulus-0084"), dict(mac=b"\0" * 6), dict(mac=b"\xff" * 6)):
        g = Guest(**{"name": b"Bad", **bad})
        if not bad.get("name", b"x"): g.s.sendall(b"GET / HTTP/1.1\r\n" + b"\r\n" * 80)
        assert g.gone(), bad; g.s.close()
    for bad in (b"\3", b"\7" + b"x" * 64, b"\2MH/../00", b"\x09", b"\5", b"\2MHPSP000\2MHPSP001", b"\2MHPSP000\4", b"\0" * 200):
        g = Guest(b"Bad"); g.s.sendall(bad); g.get(7) if bad[0] == 2 and b"/" not in bad else None; assert g.gone(), bad; g.s.close()
    time.sleep(.3); many = [Guest(b"Many%d" % i) for i in range(5)]; assert [g.list() for g in many] == [[]] * 5
    assert Guest(b"").gone(), "six at most from one device"
    a.s.sendall(b"\2MHPSP009"); assert a.get(7)[0] == 6
    slow = many[0]; slow.s.sendall(b"\2MHPSP009"); slow.get(146)     # does not read, while Anna talks on
    for i in range(50): a.s.sendall(b"\7" + b"x" * 64); time.sleep(.02)
    assert len(say("state")["people"]) == 6
    say("use", at="127.0.0.2/255.0.0.0"); assert a.gone(), "that address is no longer offered"
    say("use", at="127.0.0.1/255.255.255.252"); assert Guest(b"").gone(), "a device of another network"
    say("use", at=""); say("use", at="127.0.0.1/255.0.0.0")
    def check(name, ok, detail=""): assert ok, (name, detail)
    relay_test.run(27399, check); say("use", at=""); print("server and relay fine")

JSON = {"games": [{"name": "Monster Hunter 2G", "usercount": "3", "game_ids": ["ULUS10391"], "groups": [{"name": "MHP2Q005", "usercount": 2, "users": [{"name": "Ada"}, {"name": "B\u202eo\u0007"}]}, {"name": "", "usercount": 1, "users": [{"name": "Cy"}]}]}, {"name": "Tekken", "usercount": 4, "groups": []}, 5]}
XML = '<?xml version="1.0"?><prometheus><game name="Monster Hunter" usercount="3"><group name="MHF1X204" usercount="1"><user>Ann &amp; Co</user></group><group name="ZQWERT03" usercount="2"><user>Secret</user></group></game></prometheus>'
def reports():
    r = say("report", text=json.dumps(JSON)); assert r["all"] == 7 and r["halls"] == {"FU": [{"name": "Hall 6", "count": 2, "hunters": ["Ada", "Bo"]}, {"name": "Not in a hall", "count": 1, "hunters": ["Cy"]}]}, r
    x = say("report", text=XML); assert x["halls"] == {"F1": [{"name": "Low Rank, Hall E", "count": 1, "hunters": ["Ann & Co"]}, {"name": None, "count": 2, "hunters": []}]}, x
    for bad in ("", "[]", "{}", "<html></html>", '<!DOCTYPE x [<!ENTITY a "b">]><prometheus/>', "{" * 500): assert "error" in say("report", text=bad), bad
    l = say("list", text=json.dumps({"servers": [{"name": "A", "host": "Socom.cc", "status_xml": "file:///c:/x"}, {"name": "B", "host": "bad host"}, {"name": "C", "host": "c.example", "hidden": True}]})); assert [(s["host"], s["report"]) for s in l] == [("socom.cc", "")], l
    # A server of one's own choice: its data is read where it says, and it stays in the list
    class Site(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            b = json.dumps(JSON).encode() if self.path == "/live.json" else None
            self.send_response(200 if b else 404); self.end_headers(); self.wfile.write(b or b"")
        def log_message(self, *a): pass
    site = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Site); threading.Thread(target=site.serve_forever, daemon=True).start(); live = f"http://127.0.0.1:{site.server_port}/live.json"
    for bad in ("", "a b", "localhost", "socom.cc:80", "-x.example"): assert say("probe", host=bad).get("kind") == "Problem", bad
    p = say("probe", host="127.0.0.1:27312", report=live); assert p["host"] == "127.0.0.1" and p["reports"] and p["report"] == live and p["halls"]["FU"][0]["name"] == "Hall 6", p
    assert not say("probe", host="127.0.0.1", report=live + "x")["reports"]
    assert say("add", host="127.0.0.1", report=live, name="Mine")["all"] == ["127.0.0.1"]
    assert say("state")["custom"] == [{"Host": "127.0.0.1", "Name": "Mine", "Report": live}]
    print("reports fine")

def flares():
    """SOS flares, against a copy of the service on this PC"""
    old = service.fire("Early"); say("sos-watch")
    s = until(lambda: (s := say("sos"))["live"] and s); assert s["quests"] == 153 and s["news"] == [], s
    assert [(f["name"], f["where"], f["quest"], f["free"], f["server"]) for f in s["flares"]] == [("Early", "Public, Hall D", sos_local.QUEST["name"], 3, "socom.cc")], s
    new = service.fire("Later", hall="MHF1X201", quest=None, rank=None, free=1)["call"]["id"]
    s = until(lambda: len((s := say("sos"))["flares"]) == 2 and s); assert s["flares"][0]["name"] == "Later" and s["flares"][0]["quest"] is None and s["flares"][0]["where"] == "Low Rank, Hall B" and s["news"] == [new], s
    say("sos-come", id=new); until(lambda: say("sos")["flares"][0]["coming"] == 1)
    service.ask("PUT", "/v1/calls/" + old["call"]["id"], {"free": 1, "stage": "quest"}, old["key"]); until(lambda: say("sos")["flares"][1]["stage"] == "quest"); assert say("sos")["news"] == [new], "a change is no news"
    service.ask("DELETE", "/v1/calls/" + old["call"]["id"], None, old["key"]); until(lambda: len(say("sos")["flares"]) == 1)
    # Nonsense from outside breaks nothing
    for text in ('{"type":"call","call":{"id":"x","game":"F1","server":"a b","name":"X","free":1}}', '{"type":"call","call":{"id":"x","game":"F9","server":"socom.cc","name":"X","free":1}}', '{"type":"call"}', '{"type":"new thing"}', "pong"):
        assert len(say("sos-hear", text=text)["flares"]) == 1, text
    # Quests without a flare, as games report them
    hunt = lambda **more: service.ask("PUT", "/v1/hunts", {"game": "F1", "server": "socom.cc", "hall": "MHPSP006", "mark": "0a1b", "by": "0a1b", "quest": 1001, "hunters": 2, "size": 4, "stage": "hall", **more})
    hunt(); h = until(lambda: say("sos")["hunts"])[0]; assert (h["where"], h["hunters"], h["size"], h["left"], h["open"]) == ("Public, Hall G", 2, 4, None, True), h
    hunt(names=["Anna", "B\u202een"]); h = until(lambda: (h := say("sos")["hunts"][0])["names"] and h); assert h["party"] == "Anna (Host), Ben", h
    hunt(stage="quest", left=1790); h = until(lambda: (h := say("sos")["hunts"][0])["left"] and h); assert h["left"] == 29 and h["open"], h
    hunt(stage="quest", left=500); until(lambda: not say("sos")["hunts"][0]["open"]); assert say("sos")["all"] == len(say("sos")["flares"]) + 1
    hunt(stage="over"); until(lambda: not say("sos")["hunts"])
    print("flares fine")

def patching(iso):
    """The game with the mod from a copy of the original ISO, with the patch in web/public/patch"""
    class Site(http.server.BaseHTTPRequestHandler):
        broken, app, old = False, None, None
        def do_GET(self):
            if self.path == "/download/latest.json":
                self.send_response(200 if Site.app else 404); self.end_headers(); self.wfile.write((Site.app or "").encode()); return
            b = (ROOT / "web/public/patch" / Path(self.path).name).read_bytes()
            if Site.old:    # as the website was then, without a list of settings
                b = (ROOT / f"output/MHF1X_v{Site.old}.xdelta").read_bytes()
                if "json" in self.path: b = json.dumps({"version": Site.old, "size": len(b), "sha256": hashlib.sha256(b).hexdigest()}).encode()
            self.send_response(200); self.end_headers(); self.wfile.write(b[:-1] + b"x" if Site.broken and "xdelta" in self.path else b)
        def log_message(self, *a): pass
    site = http.server.ThreadingHTTPServer(("127.0.0.1", 27398), Site); threading.Thread(target=site.serve_forever, daemon=True).start()
    a = say("app"); own = a["own"]; assert a == {"own": own, "newest": None, "old": False, "silent": False}, a
    for text, newest, old in ((own, own, False), ("0.9", "0.9", False), (own.split(".")[0] + ".99", own.split(".")[0] + ".99", True), ("1.5.1<b>", None, False)):
        Site.app = json.dumps({"windows": {"version": text}, "android": {"version": "77.7"}}); a = say("app"); assert (a["newest"], a["old"]) == (newest, old), a
    print("newer MHX fine")
    games = here / "games"; games.mkdir(); (here / "other").mkdir(); first = games / "Original.iso"; shutil.copy(iso, first)
    version = json.loads((ROOT / "web/public/patch/latest.json").read_text())["version"]; name = f"MHF1X_v{version}.iso"
    def names(folder=games): return sorted(f.name for f in folder.iterdir())
    def make(old="", folder=games, file=first, settings=""): return say("patch", file=str(file), folder=str(folder), old=str(old) if old else "", settings=",".join(map(str, settings)))
    def sum_of(file): return hashlib.file_digest(open(file, "rb"), "md5").hexdigest()
    m = make(); assert m["file"] == str(games / name) and m["there"] and names() == [name, "Original.iso"], m
    good = hashlib.file_digest(open(games / name, "rb"), "md5").hexdigest(); built = ROOT / f"output/MHF1X_v{version}.iso"
    if built.exists(): assert good == hashlib.file_digest(open(built, "rb"), "md5").hexdigest()
    (games / name).write_bytes(b"broken"); assert make()["there"] and hashlib.file_digest(open(games / name, "rb"), "md5").hexdigest() == good, "patched again"
    older = games / "MHF1X_v1.0.0.iso"; (games / name).rename(older)
    Site.broken = True; assert "one piece" in make(older)["error"] and names() == [older.name, "Original.iso"]; Site.broken = False
    with open(older, "rb"): assert "is open" in make(older)["error"]
    assert names() == [older.name, "Original.iso"]
    assert make(older)["there"] and names() == [name, "Original.iso"], "the old one went"
    assert make(folder=here / "other")["there"] and names(here / "other") == [name]
    shutil.rmtree(here / "other"); (here / "other").mkdir()
    # Games with the mod are patched again: the same version in its place, with other settings, and back
    options = json.loads((ROOT / "web/public/patch/options.json").read_text()); mine = list(options["values"]); mine[0], mine[30] = 0, 1
    assert make(file=games / name, settings=mine)["there"] and names() == [name, "Original.iso"]
    with open(games / name, "rb") as f: f.seek(options["at"]); b = f.read(72)
    stamp = 0x811C9DC5
    for v in mine: stamp = (stamp ^ v) * 0x01000193 & 0xFFFFFFFF
    assert b == b"SETSMH1X" + bytes(mine) + (stamp | 1).to_bytes(4, "little") and sum_of(games / name) != good
    assert make(file=games / name, settings=options["values"])["there"] and sum_of(games / name) == good, "and back"
    if (ROOT / "output/MHF1X_v1.25.1.xdelta").exists():
        Site.old = "1.25.1"; old = Path(make(folder=here / "other")["file"]); Site.old = None
        assert old.name == "MHF1X_v1.25.1.iso" and sum_of(old) != good
        assert make(old, folder=here / "other", file=old)["there"] and names(here / "other") == [name] and sum_of(here / "other" / name) == good, "an older version is updated"
    bad = here / "other" / "bad.iso"; shutil.copy(games / name, bad)
    with open(bad, "r+b") as f: f.seek(400_000_000); b = f.read(1); f.seek(400_000_000); f.write(bytes([b[0] ^ 1]))
    assert "data is different" in make(folder=here / "other", file=bad)["error"] and bad.exists()
    print("patching again fine")
    assert "name of the new game" in make(first)["error"] and first.exists()
    assert "only games" in say("delete", file=str(first))["error"] and first.exists()
    assert say("delete", file=str(games / name))["gone"] and names() == ["Original.iso"]
    assert first.read_bytes() == Path(iso).read_bytes(); site.shutdown(); shutil.rmtree(games); shutil.rmtree(here / "other"); print("patching fine")

try:
    settings(); firewall(); hosting(); reports(); flares()
    if "--iso" in sys.argv: patching(sys.argv[sys.argv.index("--iso") + 1])
    program.stdin.close(); assert program.wait(10) == 0 and all(c["name"] != "Closing" for c in service.calls()); program = start()
    s = say("state"); assert s["custom"][0]["Name"] == "Mine" and not s["hosting"]      # kept for the next start
    if "--online" in sys.argv:
        t = time.time(); all = say("public"); print("public", round(time.time() - t, 1), "s", [(o["host"], o["ms"], o["reports"], {k: sum(h["count"] for h in v) for k, v in o["halls"].items()}) for o in all]); assert len(all) > 5 and any(o["reports"] for o in all[1:])
    else: assert say("add", host="127.0.0.1", name="Mine")["all"] == ["127.0.0.1"]      # the list is empty until the internet was asked
    assert "127.0.0.1" not in say("remove", host="127.0.0.1")["all"]
    t = time.time(); found = say("search"); print("search", found["ms"], "ms", [f["host"] for f in found["found"]])
    if "--wifi" in sys.argv: wifi()
    print("ALL PASS")
finally:
    program.kill(); service.stop()
