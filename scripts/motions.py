"""The movements of the monsters and the hunter: python scripts/motions.py [game.iso] writes them to output/motions.

A file of movements starts with pairs of (count, offset), one per group: monsters have some for the whole body and
for parts of it. At the offset are as many u32 offsets of movements, 0xFFFFFFFF for none.
A movement is u32 0x80000002, joints, size, 1 if it repeats, frame to go back to. A joint is u32 kinds of channels |
0x80000000, channels, size. A channel is u32 kind | 0x80120000, keys, size, and keys of 4 s16: value, frame and the
slope before and behind it. There are 60 frames in a second; the game moves on by 2 in each of its 30.
"""
import csv
import json
import struct
import sys

from gamedata import NAMES
from gamefiles import ROOT, open_iso

GAME_TASK, GAME_TASK_BASE = 52, 0x098D4F80
FILES = 0x099FF050              # u16 per monster from number 0, in game_task.ovl; 0xFFFF for none
MONSTERS = 51
HUNTER = (4958, 4959, 4960, 4961, 4964)
UNSURE = (4962, 4963)       # between those of the hunter, but with as many joints as a Felyne
MOVEMENT, KEYS = 0x80000002, 0x8012
NONE = 0xFFFFFFFF
KINDS = {1: "size x", 2: "size y", 4: "size z", 8: "turn x", 0x10: "turn y", 0x20: "turn z",
         0x40: "place x", 0x80: "place y", 0x100: "place z"}


def movement(data, at):
    magic, joints, size, again, back = struct.unpack_from("<5I", data, at)
    if magic != MOVEMENT:
        raise ValueError("no movement at 0x%X" % at)
    end, at, result, frames = at + size, at + 20, [], 0
    for _ in range(joints):
        kinds, channels, joint_size = struct.unpack_from("<3I", data, at)
        joint_end, at, joint = at + joint_size, at + 12, {}
        for _ in range(channels):
            kind, keys, channel_size = struct.unpack_from("<3I", data, at)
            if kind >> 16 != KEYS or channel_size != 12 + 8 * keys:
                raise ValueError("unknown channel 0x%X at 0x%X" % (kind, at))
            joint[KINDS[kind & 0xFFFF]] = rows = [struct.unpack_from("<4h", data, at + 12 + 8 * k) for k in range(keys)]
            frames = max(frames, rows[-1][1])
            at += channel_size
        if at != joint_end or sum(k for k, n in KINDS.items() if n in joint) != kinds & 0x7FFFFFFF:
            raise ValueError("joint does not fit at 0x%X" % at)
        result.append(joint)
    if at != end:
        raise ValueError("movement does not fit at 0x%X" % at)
    return {"frames": frames, "repeats": bool(again), "back_to": back, "joints": result}


def file(data):
    """{(group, number): movement}"""
    first, groups = struct.unpack_from("<I", data, 4)[0], {}
    for g in range(first // 8):
        count, at = struct.unpack_from("<2I", data, 8 * g)
        if at in (0, NONE) or not 0 < count < 1000:
            continue
        for n, offset in enumerate(struct.unpack_from("<%dI" % count, data, at)):
            if offset != NONE:
                groups[g, n] = movement(data, offset)
    return groups


def files(databin):
    task = databin.read(GAME_TASK)
    return struct.unpack_from("<%dH" % MONSTERS, task, FILES - GAME_TASK_BASE)


def main():
    databin = open_iso(sys.argv[1] if len(sys.argv) > 1 else None).databin
    databin = databin() if callable(databin) else databin
    out = ROOT / "output" / "motions"
    out.mkdir(parents=True, exist_ok=True)
    owners = {entry: ["Hunter"] for entry in HUNTER}
    owners.update({entry: ["not sure"] for entry in UNSURE})
    for number, entry in enumerate(files(databin)):
        if number and entry != 0xFFFF:
            owners.setdefault(entry, []).append(NAMES.get(number, "number %d" % number))
    with open(out / "movements.csv", "w", newline="", encoding="utf-8-sig") as f:
        table = csv.writer(f)
        table.writerow(["file", "who", "group", "movement", "frames", "seconds", "repeats", "back to frame", "joints",
                        "moves by x", "moves by y", "moves by z"])
        for entry, names in sorted(owners.items()):
            found = file(databin.read(entry))
            for (group, number), m in sorted(found.items()):
                root = m["joints"][0]
                way = [r[-1][0] - r[0][0] if (r := root.get("place " + a)) else 0 for a in "xyz"]
                table.writerow([entry, ", ".join(names), group, number, m["frames"], round(m["frames"] / 60, 2), "yes" if m["repeats"] else "no",
                                m["back_to"], len(m["joints"]), *way])
            with open(out / ("%d.json" % entry), "w", encoding="utf-8") as g:
                json.dump({"file": entry, "who": names, "key": ["value", "frame", "slope before", "slope behind"],
                           "movements": [{"group": k[0], "movement": k[1], **m} for k, m in sorted(found.items())]}, g,
                          separators=(",", ":"))
    print("OK:", out)


if __name__ == "__main__":
    main()
