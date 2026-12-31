#!/usr/bin/env python3
"""What the log of a debug build says: python scripts/read_log.py path/to/PSP/SAVEDATA/MHF1XLOG.CSV [--all]

The game adds to the log while it runs (asm/debug.asm). Without --all, only the last start of the game counts.
Frames are steps of the game's logic, 30 a second, with 60 FPS on too.
"""
import argparse
import csv
from collections import defaultdict
from statistics import mean

COLUMNS = ("start", "slot", "who", "kind", "action", "movement", "frames", "clock", "safe_from", "safe", "hits_from",
           "hits", "lost", "dodge", "protection", "fps60", "monster", "touched", "to_dodge", "to_first", "to_full")
WAITED = 60000      # microseconds from the button to the dodge: more means that it waited for another movement


def read(path, everything=False):
    lines = []
    with open(path, encoding="latin-1", newline="") as file:
        for row in csv.reader(file):
            if row and row[0].startswith("start"):
                lines = lines if everything else []
            elif len(row) == len(COLUMNS):      # older logs had fewer
                lines.append({name: value if name == "who" else int(value) for name, value in zip(COLUMNS, row)})
    return lines


def dodges(lines):
    print("DODGES of the player\n  start  kind  frames  safe    60 FPS  attack touched  health lost")
    groups = defaultdict(list)
    for line in lines:
        if line["slot"] or not line["dodge"]:
            continue
        safe = "%d-%d" % (line["safe_from"], line["safe_from"] + line["safe"] - 1)
        print("%7d  %4d  %6d  %-7s %-7s %14d  %11d%s" % (line["start"], line["dodge"], line["frames"], safe,
              "on" if line["fps60"] else "off", line["touched"], line["lost"], "  THROUGH" if line["touched"] else ""))
        if line["to_full"] and line["to_dodge"] < WAITED:
            groups[line["fps60"]].append(line)
    print("\nBUTTON TO PICTURE, average in milliseconds")
    for on, found in sorted(groups.items()):
        times = [mean(line[name] for line in found) / 1000 for name in ("to_dodge", "to_first", "to_full")]
        print("  %d FPS, %d dodges: the dodge begins %.1f, first picture %.1f, finished picture %.1f" % (
              60 if on else 30, len(found), *times))


def monsters(lines):
    groups = defaultdict(list)
    for line in lines:
        if line["slot"] and line["hits"]:
            groups[line["who"], line["monster"], line["kind"], line["action"], line["movement"]].append(line)
    print("\nATTACKS of the monsters\n  who                 action  movement  seen  frames   can hit from-to")
    for (who, number, kind, action, movement), found in sorted(groups.items()):
        frames = sorted({line["frames"] for line in found})
        first = min(line["hits_from"] for line in found)
        last = max(line["hits_from"] + line["hits"] - 1 for line in found)
        print("  %-18s %7s  %8d  %4d  %-8s %d-%d" % ("%s (%d)" % (who, number), "%d.%d" % (kind, action), movement,
              len(found), "-".join(map(str, sorted({frames[0], frames[-1]}))), first, last))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("log")
    ap.add_argument("--all", action="store_true", help="every start of the game in the file, not only the last")
    a = ap.parse_args()
    lines = read(a.log, a.all)
    if not lines:
        raise SystemExit("No movements in it. Choose \"Table, log\" in Options, View, Movement Table, and play a quest")
    dodges(lines)
    monsters(lines)


if __name__ == "__main__":
    main()
