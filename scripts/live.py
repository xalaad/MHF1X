#!/usr/bin/env python3
"""Reads the running game: docs/DEBUGGING.md explains how.

    python scripts/live.py                            what runs, the hunter, the quest and the monsters, until Ctrl+C
    python scripts/live.py read SAVE_PTR              a word at a name of asm/game.asm, a label of the mod, or an address
    python scripts/live.py read "[SAVE_PTR]+SAVE_MONEY" s32    [ ] follows a pointer
    python scripts/live.py read 0x09A53F70 u32 20     several in a row: u8 s8 u16 s16 u32 s32 float text hex
    python scripts/live.py watch "[SAVE_PTR]+SAVE_MONEY"       says when it changes
    python scripts/live.py code MoneyHook 20          the code there, as it is in memory now

PPSSPP needs Settings, Tools, Developer tools, "Allow remote debugger". It only reads: nothing is ever written to the game.
Labels of the mod need the .sym file of a debug build. It is looked for in output/, or give it with --sym.
"""
import argparse
import base64
import json
import os
import re
import socket
import struct
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TYPES = {"u8": "B", "s8": "b", "u16": "H", "s16": "h", "u32": "I", "s32": "i", "float": "f"}
GAME = "ULUS10084"


class Failed(Exception):
    pass


class Ppsspp:
    """PPSSPP's debugger: JSON over a WebSocket on this computer."""

    def __init__(self, port):
        self.at, self.count = b"", 0
        self.socket = socket.create_connection(("127.0.0.1", port), timeout=3)
        key = base64.b64encode(os.urandom(16)).decode()
        self.socket.sendall(("GET /debugger HTTP/1.1\r\nHost: 127.0.0.1:%d\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n"
                             "Sec-WebSocket-Key: %s\r\nSec-WebSocket-Version: 13\r\n"
                             "Sec-WebSocket-Protocol: debugger.ppsspp.org\r\n\r\n" % (port, key)).encode())
        while b"\r\n\r\n" not in self.at:
            self._more()
        head, self.at = self.at.split(b"\r\n\r\n", 1)
        if b" 101 " not in head.split(b"\r\n")[0]:
            raise Failed("port %d is not PPSSPP's debugger" % port)

    def _more(self):
        data = self.socket.recv(65536)
        if not data:
            raise Failed("PPSSPP closed the connection")
        self.at += data

    def _take(self, size):
        while len(self.at) < size:
            self._more()
        data, self.at = self.at[:size], self.at[size:]
        return data

    def _send(self, kind, data):
        mask, size = os.urandom(4), len(data)
        head = bytes([0x80 | kind]) + (bytes([0x80 | size]) if size < 126 else struct.pack(">BH", 0xFE, size))
        self.socket.sendall(head + mask + bytes(b ^ mask[i % 4] for i, b in enumerate(data)))

    def _message(self):
        whole = b""
        while True:
            first, size = self._take(2)
            size &= 0x7F
            if size > 125:
                size = struct.unpack(">H" if size == 126 else ">Q", self._take(2 if size == 126 else 8))[0]
            data = self._take(size)
            if first & 0xF == 9:
                self._send(10, data)
            elif first & 0xF == 8:
                raise Failed("PPSSPP closed the connection")
            elif first & 0xF < 3:
                whole += data
                if first & 0x80:
                    return json.loads(whole)

    def ask(self, event, **what):
        self.count += 1
        self._send(1, json.dumps(dict(what, event=event, ticket=self.count)).encode())
        while True:
            answer = self._message()
            if answer.get("ticket") == self.count:
                if answer["event"] == "error":
                    raise Failed(answer["message"])
                return answer

    def read(self, address, size):
        return base64.b64decode(self.ask("memory.read", address=address, size=size)["base64"])

    def value(self, address, kind="u32"):
        return struct.unpack("<" + TYPES[kind], self.read(address, struct.calcsize(TYPES[kind])))[0]


def ports():
    """Where programs named PPSSPP listen on this computer. Only Windows can tell; elsewhere use --port."""
    if os.name != "nt":
        return []
    run = lambda *command: subprocess.run(command, capture_output=True, text=True, errors="replace").stdout
    ids = {line.split('","')[1] for line in run("tasklist", "/fo", "csv", "/nh").splitlines() if line.lower().startswith('"ppsspp')}
    rows = [line.split() for line in run("netstat", "-ano", "-p", "tcp").splitlines()]
    return sorted({int(r[1].rsplit(":", 1)[1]) for r in rows if len(r) == 5 and r[4] in ids and r[2].endswith(":0")})


def connect(port):
    for one in [port] if port else ports():
        try:
            return Ppsspp(one)
        except (OSError, Failed):
            pass
    raise Failed("No PPSSPP to talk to. Start the game and switch on Settings, Tools, Developer tools, Allow remote debugger"
                 + (", or check --port." if port else ". If it is on, give its port with --port."))


def names(sym):
    found = {}
    sym = Path(sym) if sym else max((ROOT / "output").glob("*.sym"), key=lambda f: f.stat().st_mtime, default=None)
    if sym:
        for line in sym.read_text("latin-1").splitlines():
            part = re.match(r"([0-9A-Fa-f]{8}) ([A-Za-z_]\w*)$", line.strip())
            if part:
                found[part[2].lower()] = int(part[1], 16)
    for line in (ROOT / "asm/game.asm").read_text("utf-8").splitlines():
        part = re.match(r"(\w+)\s+equ\s+(0x[0-9A-Fa-f]+|\d+)\s*(;|$)", line)
        if part:
            found[part[1].lower()] = int(part[2], 0)
    return found


class Reader:
    def __init__(self, game, known):
        self.game, self.known = game, known

    def place(self, text):
        """The address that "[HUD_PTR]+HUD_HUNTER" means."""
        parts = re.findall(r"0x[0-9A-Fa-f]+|\w+|[\[\]+-]", text)
        if "".join(parts) != re.sub(r"\s", "", text):
            raise Failed("cannot read %r" % text)
        address = self._sum(parts)
        if parts:
            raise Failed("too much in %r" % text)
        return address

    def _sum(self, parts):
        total, sign = 0, 1
        while True:
            if not parts:
                raise Failed("something is missing at the end")
            part = parts.pop(0)
            if part == "[":
                value = self.game.value(self._sum(parts))
                if not parts or parts.pop(0) != "]":
                    raise Failed("a ] is missing")
            elif re.match(r"\d", part):
                value = int(part, 0)
            elif part.lower() in self.known:
                value = self.known[part.lower()]
            else:
                raise Failed("there is no %r in asm/game.asm or the .sym file" % part)
            total += sign * value
            if not parts or parts[0] not in "+-":
                return total
            sign = 1 if parts.pop(0) == "+" else -1

    def read(self, text, kind, count):
        address = self.place(text)
        if kind == "text":
            return self.game.read(address, count if count > 1 else 64).split(b"\0")[0].decode("latin-1")
        if kind == "hex":
            return self.game.read(address, count if count > 1 else 16).hex(" ")
        code = "<%d%s" % (count, TYPES[kind])
        values = struct.unpack(code, self.game.read(address, struct.calcsize(code)))
        return "  ".join("%g" % v if kind == "float" else "%d (0x%X)" % (v, v & (1 << 8 * struct.calcsize(TYPES[kind])) - 1) for v in values)

    def __getitem__(self, name):
        return self.known[name.lower()]


def overview(r):
    """What runs, in lines."""
    game, at = r.game, lambda unit, name, kind: r.game.value(unit + r[name], kind)
    save, quest, hud = (game.value(r[name]) for name in ("SAVE_PTR", "QUEST_PTR", "HUD_PTR"))
    if not save or at(save, "SAVE_ROOM", "u8") == r["SAVE_ROOM_NONE"]:
        return ["No hunter is loaded yet."]
    if at(save, "SAVE_TOWN", "u8") & 1 or not quest or not hud:
        return ["In town. Money %dz." % at(save, "SAVE_MONEY", "s32")]
    hunter = at(hud, "HUD_HUNTER", "u32")
    if not hunter:
        return ["Between town and quest."]
    left = at(quest, "QUEST_TIMER", "s32") // 30
    lines = ["Quest: phase %d, %d'%02d\" left" % (at(quest, "QUEST_PHASE", "u8"), left // 60, left % 60), "",
             "unit      id  area         HP  action   movement   safe   position"]
    for unit in (hunter, *struct.unpack("<%dI" % r["MONSTER_SLOTS"], game.read(r["MONSTER_LIST"], 4 * r["MONSTER_SLOTS"]))):
        if not 0x08800000 <= unit < 0x0C000000:
            continue
        who = "hunter" if unit == hunter else "%3d" % at(unit, "UNIT_ID", "u8")
        lines.append("%08X  %-6s %2d  %5d/%-5d  %2d.%-4d  %8d  %5d   %s" % (
            unit, who, at(unit, "UNIT_AREA", "u8"), at(unit, "UNIT_HP", "s16"), at(unit, "UNIT_MAX_HP", "s16"),
            at(unit, "UNIT_CLASS", "u8"), at(unit, "UNIT_ACTION", "u8"), at(unit, "UNIT_MOVEMENT", "u16"), at(unit, "UNIT_SAFE", "u16"),
            " ".join("%.0f" % v for v in struct.unpack("<3f", game.read(unit + r["UNIT_SPOT"], 12)))))
    return lines


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("what", nargs="?", default="overview", choices=("overview", "read", "watch", "code"))
    ap.add_argument("place", nargs="?", help="a name, an address, or a sum of them; [ ] follows a pointer")
    ap.add_argument("kind", nargs="?", default="", help="how to read it (default: u32), or how many instructions")
    ap.add_argument("count", nargs="?", type=int, default=1, help="how many in a row")
    ap.add_argument("--port", type=int, help="PPSSPP's port, if it is not found by itself")
    ap.add_argument("--sym", help="the labels of the build that runs (default: the newest in output/)")
    ap.add_argument("--every", type=float, default=0.25, help="seconds between two looks (default: %(default)s)")
    ap.add_argument("--once", action="store_true", help="the overview only once")
    a = ap.parse_args()
    if a.what != "overview" and not a.place:
        ap.error(a.what + " needs a place")
    kind = a.kind or "u32"
    if a.what in ("read", "watch") and kind not in (*TYPES, "text", "hex"):
        ap.error("the kinds are " + " ".join((*TYPES, "text", "hex")))
    try:
        game = connect(a.port)
        runs = game.ask("game.status").get("game")
        if not runs or runs["id"] != GAME:
            raise Failed("PPSSPP runs %s, not %s" % (runs["id"] if runs else "no game", GAME))
        r = Reader(game, names(a.sym))
        if a.what == "read":
            print(r.read(a.place, kind, a.count))
        elif a.what == "code":
            for line in game.ask("memory.disasm", address=r.place(a.place), count=int(a.kind or 16))["lines"]:
                print("%08X  %-8s %s" % (line["address"], line["name"], line["params"]))
        else:
            look = (lambda: [r.read(a.place, kind, a.count)]) if a.what == "watch" else lambda: overview(r)
            before = None
            while True:
                now = look()
                if now != before:
                    print("\n".join(now) if a.what == "overview" else time.strftime("%H:%M:%S  ") + now[0], flush=True)
                    if a.what == "overview":
                        print()
                before = now
                if a.once:
                    break
                time.sleep(a.every)
    except KeyboardInterrupt:
        pass
    except (Failed, OSError) as error:
        sys.exit(str(error))


if __name__ == "__main__":
    main()
