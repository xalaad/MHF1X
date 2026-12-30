"""Make the game's part of the website from your ISO: the database, 3D models, pictures, artwork and music.

    python scripts/export_web.py [ISO] [--data]

Writes web/data/mhf1.db and web/public/game/. With --data only the database. They hold the game's material, so
they stay out of the repository. Needs Pillow, NumPy and imageio-ffmpeg.
"""
import argparse
import json
import math
import os
import shutil
import struct
import subprocess
from concurrent.futures import ProcessPoolExecutor

import imageio_ffmpeg
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import models
import pictures
import site_db
import weakness
from export_data import Export
from gamedata import GameData
from gamefiles import ROOT, open_iso

PUBLIC = ROOT / "web/public/game"
ARTWORK = "PSP_GAME/PIC1.PNG"
THEME = 5812                # in DATA.BIN: the piece the game's icon plays in the PSP's menu, in full
DISC, STRIP = (243, 137, 121), (15, 15, 117, 257)   # in the artwork: the carving, and the cloth left of it
ICON_SHEET, ICONS, TINTS = 4930, 39, 11     # in DATA.BIN: the picture with the icons of the items
ICON_PLACES, TINT_COLOURS = 0x088F0B80 + 12 * 0x4A, 0x088F1CA8
POSTER, SHARE = (960, 620), (1200, 630)
SMALL = {"monsters": (320, 207), "weapons": (144, 144), "armor": (144, 144)}
SIDE, BIGGEST = 34, 1300    # dots for each metre in the pictures for the line-up, and the widest of them
SET = (220, 360)            # the picture of a hunter in a whole set
SLANTED = 0.7               # how far a weapon leans in its small picture
WITH_SHIELD = {"Sword and Shield", "Dual Blades", "Lance"}
FACES, HAIR = range(8), range(1, 10)    # for hunters without a helmet
WORKERS = min(8, max(2, (os.cpu_count() or 4) // 2))


def draw_monster(databin, number, name, large, backdrop):
    mesh = models.monster(weakness.Monsters(databin), databin, number)
    folder = PUBLIC / "monsters"
    models.save(mesh, folder / (name + "-model"))
    image, _ = pictures.draw(models.look_from(mesh, weakness.TURN, weakness.TILT), POSTER)
    image.save(folder / (name + ".webp"), quality=86)
    image.resize(SMALL["monsters"], Image.LANCZOS).save(folder / (name + "-small.webp"), quality=84)
    side = models.look_from(mesh, -math.pi / 2, 0)
    size = [max(24, round(n * min(SIDE, BIGGEST / models.size(mesh)[0]))) for n in models.size(mesh)]
    image_side, _ = pictures.draw(side, size, 0)
    image_side.save(folder / (name + "-side.webp"), quality=84)
    share = backdrop.copy()
    big = image.resize((930, 600), Image.LANCZOS)
    share.paste(big, ((SHARE[0] - big.width) // 2, 15), big)
    share.save(folder / (name + "-share.jpg"), quality=84, optimize=True)


def draw_weapon(databin, number, klass):
    mesh = models.weapon(databin, number, klass in WITH_SHIELD)
    models.save(mesh, PUBLIC / "weapons" / ("%d-model" % number))
    small = models.look_from(mesh, 0.35, 0)
    for points in (small.places, small.normals):
        points[:] = models.turned(points, 0, -SLANTED, (0, 1), False)
    image, _ = pictures.draw(small, SMALL["weapons"], 6)
    image.save(PUBLIC / "weapons" / ("%d-small.webp" % number), quality=84)


def draw_armor(databin, gender, part, number):
    mesh = models.armor(databin, gender, part, number)
    if not mesh:
        return
    path = PUBLIC / "armor" / ("%s-%s-%d-model" % (gender, part, number))
    models.save(mesh, path)
    if part != "face":
        image, _ = pictures.draw(models.look_from(mesh, 0.45, 0.1), SMALL["armor"], 6)
        image.save(path.with_name(path.name.replace("-model", "-small.webp")), quality=84)


def draw_set(databin, name, gender, looks):
    image, _ = pictures.draw(models.look_from(models.hunter(databin, gender, looks), 0.4, 0.06), SET, 6)
    image.save(PUBLIC / "sets" / ("%s-%s.webp" % (name, gender)), quality=82)


def work(job):
    path, jobs = job
    databin = open_iso(path).databin()
    for call, *values in jobs:
        call(databin, *values)


def artwork(iso):
    """The carving on its own, the cloth as a tile, and both as the picture for shared links."""
    source = PUBLIC / "source.png"
    source.write_bytes(iso.read(ARTWORK))
    art = Image.open(source).convert("RGB")
    art.load()
    source.unlink()
    x, y, r = DISC
    disc = art.crop((x - r, y - r, x + r, y + r)).resize((768, 768), Image.LANCZOS)
    mask = Image.new("L", disc.size, 0)
    ImageDraw.Draw(mask).ellipse((6, 6, 762, 762), fill=255)
    disc.putalpha(mask.filter(ImageFilter.GaussianBlur(3)))
    disc.save(PUBLIC / "carving.webp", quality=84)
    disc.resize((192, 192), Image.LANCZOS).save(PUBLIC / "icon.png", optimize=True)

    half = art.crop(STRIP)
    tile = Image.new("RGB", (half.width * 2, half.height))
    tile.paste(half, (0, 0))
    tile.paste(half.transpose(Image.FLIP_LEFT_RIGHT), (half.width, 0))
    tile = tile.resize((tile.width * 2, tile.height * 2), Image.LANCZOS)
    tile.save(PUBLIC / "cloth.webp", quality=80)

    share = Image.new("RGB", SHARE)
    for left in range(0, SHARE[0], tile.width):
        for top in range(0, SHARE[1], tile.height):
            share.paste(tile, (left, top))
    share = share.point(lambda v: v * 6 // 10)
    big = disc.resize((600, 600), Image.LANCZOS)
    share.paste(big, ((SHARE[0] - 600) // 2, 15), big)
    share.save(PUBLIC / "share.jpg", quality=84, optimize=True)
    return share.point(lambda v: v * 7 // 10)


def icons(iso):
    """The icons of the items in one picture: a column for each icon, a row for each of the game's colours."""
    game = GameData(iso)
    sheet = Image.fromarray(pictures.textures(iso.databin().read(ICON_SHEET))[0].copy(), "RGBA")
    every = Image.new("RGBA", (ICONS * 24, TINTS * 24))
    for icon in range(ICONS):
        x, y, w, h = game.at(ICON_PLACES + 12 * icon, "4h")
        cut = np.asarray(sheet.crop((x, y, x + w, y + h))).astype(int)
        for tint in range(TINTS):
            colour = np.array([*game.at(TINT_COLOURS + 4 * tint, "3B"), 255])
            every.paste(Image.fromarray((cut * colour // 255).astype("u1"), "RGBA"), (icon * 24, tint * 24))
    every.save(PUBLIC / "items.png", optimize=True)


def music(databin):
    """The theme as an MP3. Returns where the game itself starts again, in seconds: it is in the file's "smpl" part."""
    data = databin.read(THEME)
    at = data.index(b"smpl") + 8
    start, end = struct.unpack_from("<2I", data, at + 36 + 8)
    rate, = struct.unpack_from("<I", data, data.index(b"fmt ") + 12)
    done = subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-y", "-loglevel", "error", "-i", "pipe:0", "-b:a", "128k",
                           "-map_metadata", "-1", str(PUBLIC / "theme.mp3")], input=data, capture_output=True)
    if done.returncode:
        raise SystemExit("the music could not be converted: " + done.stderr.decode(errors="replace"))
    return {"start": start / rate, "end": (end + 1) / rate}


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("iso", nargs="?")
    parser.add_argument("--data", action="store_true", help="only the database")
    args = parser.parse_args()
    iso = open_iso(args.iso)
    counts, looks = site_db.write(Export(GameData(iso)))
    print("OK: %s: %s" % (site_db.FILE, ", ".join("%d %s" % (n, name.replace("_", " ")) for name, n in counts.items())))
    if args.data:
        icons(iso)
        return

    if PUBLIC.exists():
        shutil.rmtree(PUBLIC)
    for kind in SMALL:
        (PUBLIC / kind).mkdir(parents=True)
    (PUBLIC / "sets").mkdir()
    backdrop = artwork(iso)
    icons(iso)
    loop = music(iso.databin())
    (PUBLIC / "theme.json").write_text(json.dumps(loop), "utf-8")
    jobs = [(draw_monster, *row, backdrop) for row in looks["monsters"]]
    jobs += [(draw_weapon, *row) for row in looks["weapons"]] + [(draw_armor, *row) for row in looks["armor"]]
    jobs += [(draw_set, *row) for row in looks["sets"]]
    for gender in models.PARTS:
        bare = [("face", n) for n in FACES] + [("head", n) for n in HAIR] + [(p, 0) for p in ("chest", "arms", "legs")]
        jobs += [(draw_armor, gender, part, n) for part, n in bare]
    with ProcessPoolExecutor(WORKERS) as pool:
        list(pool.map(work, [(iso.path, jobs[i::WORKERS * 8]) for i in range(WORKERS * 8)]))
    print("OK: %s: %d models and sets" % (PUBLIC, len(jobs)))


if __name__ == "__main__":
    main()
