"""The game's models of monsters, weapons, armor and hunters, for the website: scripts/export_web.py uses it.

A model is three entries of DATA.BIN: its surfaces, its skeleton and its textures.
"""
import json
import math
import struct
from dataclasses import dataclass, replace

import numpy as np
from PIL import Image

import pictures
import weakness

HUNTERS = 68                # in DATA.BIN: all parts of the women, then those of the men
WEAPONS = 3531              # by the number in the weapon's row, 250 of them
WEAPON_COUNT = 250
# The first model of each part. Number 0 is the bare body; a piece's row has its number for men, then for women.
PARTS = {"male": {"legs": 576, "face": 665, "head": 689, "chest": 818, "arms": 937, "waist": 1052, "end": 1152},
         "female": {"legs": 0, "face": 90, "head": 114, "chest": 243, "arms": 361, "waist": 476, "end": 576}}
ORDER = ("legs", "face", "head", "chest", "arms", "waist", "end")
HIGHER = {"head": 14, "arms": 14}       # their skeletons begin at the chest, the others at the hips
NECK = (0, 49, -2)
SHOULDER, ELBOW = (18, 36, -2), (46, 36, -2)
UPPER_ARM = {"chest": {5: 1, 7: -1}, "arms": {j: 1 for j in (3, 4, 5)} | {j: -1 for j in (7, 8, 9)}}
FOREARM = {4: 1, 5: 1, 8: -1, 9: -1}
LOWERED, BENT = math.radians(68), math.radians(18)
OFF_HAND, GAP = 3, 6        # the joint of the shield or second blade
WIDEST = 32767
PER_METRE = 100
FACE, HAIR = 2, 1           # of the hunters in the pictures of whole sets


@dataclass
class Mesh:
    """n triangles. Corners are places (n, 3, 3), normals (n, 3, 3) and places in a texture (n, 3, 2)."""
    places: np.ndarray
    normals: np.ndarray
    spots: np.ndarray
    sheet: np.ndarray       # which texture, (n)
    row: np.ndarray         # row of the hitzone table + 1, or 0, (n)
    sheets: list            # the textures, height x width x RGBA


def read(databin, entry):
    model, bones, textures = (databin.read(entry + i) for i in range(3))
    sheets, sheet_of = pictures.textures(textures), pictures.material_textures(model)
    surfaces = [s for s in weakness.surfaces(model) if sheet_of[s[2]] < len(sheets)]
    return surfaces, bones, sheets, sheet_of


def mesh_of(corners, surfaces, sheets, sheet_of, rows=None):
    n = len(surfaces)
    array = lambda values, *shape: np.array(values, float).reshape(n, 3, *shape)
    return Mesh(array([[c[0] for c in t] for t in corners], 3), array([[c[1] for c in t] for t in corners], 3),
                array([s[1] for s in surfaces], 2), np.array([sheet_of[s[2]] for s in surfaces], int),
                np.array([r + 1 for r in rows] if rows is not None else [0] * n, int), sheets)


def monster(monsters, databin, number):
    look, number = monsters.look(number), pictures.SAME_MODEL.get(number, number)
    surfaces, bones, sheets, sheet_of = read(databin, weakness.MODELS + 3 * weakness.MODEL_ORDER.index(number))
    parents, joints = weakness.skeleton(bones)
    corners, _ = weakness.attach_tail([s[0] for s in surfaces], parents, pictures.STUMP.get(look))
    rows = weakness.rows_of(corners, parents, joints, monsters.hurtboxes(number))
    corners = weakness.pose(corners, parents, joints, look)
    return mesh_of(corners, surfaces, sheets, sheet_of, rows)


def size(mesh):
    """Length and height in metres. A hunter is 1.8 m tall, and all models have the same scale."""
    span = np.ptp(mesh.places.reshape(-1, 3), axis=0) / PER_METRE
    return round(float(span[2]), 2), round(float(span[1]), 2)


def weapon(databin, number, pair):
    """Upright. pair: has a shield or second blade, which goes beside it instead of inside"""
    surfaces, _, sheets, sheet_of = read(databin, WEAPONS + 3 * number)
    mesh = mesh_of([s[0] for s in surfaces], surfaces, sheets, sheet_of)
    size = np.ptp(mesh.places.reshape(-1, 3), axis=0)
    up, wide, deep = np.argsort(size)[::-1]
    turn = np.zeros((3, 3))
    turn[0, wide] = turn[1, up] = 1
    turn[2, deep] = 1 if np.linalg.det(turn + np.outer([0, 0, 1], np.eye(3)[deep])) > 0 else -1
    mesh.places, mesh.normals = mesh.places @ turn.T, mesh.normals @ turn.T
    off = np.array([weakness.held_by(s[0][0]) == OFF_HAND for s in surfaces])
    if pair and off.any() and not off.all():
        main, other = (mesh.places[m].reshape(-1, 3) for m in (~off, off))
        mesh.places[off] += (main[:, 0].max() - other[:, 0].min() + GAP, (main[:, 1].mean() - other[:, 1].mean()) * 0.6, 0)
    return mesh


def part_count(gender, part):
    starts = PARTS[gender]
    return starts[ORDER[ORDER.index(part) + 1]] - starts[part]


def turned(points, centre, angle, axes, shift=True):
    """Turned by an angle in the plane of two axes, about a centre unless they are directions"""
    out, (a, b) = points - centre if shift else points.copy(), axes
    p, q = out[..., a].copy(), out[..., b].copy()
    out[..., a], out[..., b] = p * math.cos(angle) - q * math.sin(angle), p * math.sin(angle) + q * math.cos(angle)
    return out + centre if shift else out


def armor(databin, gender, part, number):
    """A part of a hunter, standing with the arms down instead of spread as in the file. None if there is none."""
    if number >= part_count(gender, part):
        return None
    surfaces, bones, sheets, sheet_of = read(databin, HUNTERS + 3 * (PARTS[gender][part] + number))
    if len(surfaces) < 3:
        return None
    mesh = mesh_of([s[0] for s in surfaces], surfaces, sheets, sheet_of)
    if part == "face":
        mesh.places += NECK
    mesh.places[..., 1] += HIGHER.get(part, 0)
    arm = UPPER_ARM.get(part)
    if arm:
        joints = np.array([[weakness.held_by(c) for c in s[0]] for s in surfaces])
        for joint, side in arm.items():
            held = joints == joint
            places, normals = mesh.places[held], mesh.normals[held]
            if part == "arms" and joint in FOREARM:
                elbow = np.array(ELBOW) * (side, 1, 1)
                places = turned(places, elbow, -side * BENT, (0, 2))
                normals = turned(normals, elbow, -side * BENT, (0, 2), False)
            shoulder = np.array(SHOULDER) * (side, 1, 1)
            mesh.places[held] = turned(places, shoulder, -side * LOWERED, (0, 1))
            mesh.normals[held] = turned(normals, shoulder, -side * LOWERED, (0, 1), False)
    return mesh


def hunter(databin, gender, looks):
    """A whole hunter. looks: the model of each part; a helmet of number 0 can't be seen, so the hair is shown."""
    parts = [("face", FACE), ("head", looks.get("head") or HAIR), *((p, looks[p]) for p in ("chest", "arms", "waist", "legs"))]
    return together(*filter(None, (armor(databin, gender, part, number) for part, number in parts)))


def together(*meshes):
    sheets, moved = [], []
    for mesh in meshes:
        moved.append(mesh.sheet + len(sheets))
        sheets += mesh.sheets
    join = lambda name: np.concatenate([getattr(m, name) for m in meshes])
    return Mesh(join("places"), join("normals"), join("spots"), np.concatenate(moved), join("row"), sheets)


def save(mesh, path, quality=88):
    """path.bin for the viewer in web/src/lib/viewer.ts, and path.webp with the textures side by side.

    path.bin: u32 length of a JSON header, the header, then 16 bytes for each corner: s16 x 3 place, s8 x 3
    normal, u8 texture, u16 x 2 place in the texture / 2, u8 row of the hitzone table + 1, 0.
    """
    used = sorted(set(mesh.sheet.tolist()))
    sheets = [mesh.sheets[i] for i in used]
    wide, spots, x, y, line = 1024, [], 0, 0, 0
    for sheet in sheets:
        h, w = sheet.shape[:2]
        if x + w > wide:
            x, y, line = 0, y + line, 0
        spots.append((x, y, w, h))
        x, line = x + w, max(line, h)
    size = max(x + w for x, _, w, _ in spots), max(y + h for _, y, _, h in spots)
    atlas = Image.new("RGBA", size)
    for sheet, (x, y, _, _) in zip(sheets, spots):
        atlas.paste(Image.fromarray(np.ascontiguousarray(sheet), "RGBA"), (x, y))
    atlas.save(path.with_suffix(".webp"), quality=quality, exact=True)

    low, high = (f(mesh.places.reshape(-1, 3), axis=0) for f in (np.min, np.max))
    scale = max(abs(low).max(), abs(high).max()) / WIDEST
    normals = pictures.smooth(mesh.places, mesh.normals)
    corner = np.zeros(len(mesh.places) * 3, [("place", "<i2", 3), ("normal", "i1", 3), ("sheet", "u1"),
                                             ("spot", "<u2", 2), ("row", "u1"), ("none", "u1")])
    corner["place"] = np.round(mesh.places.reshape(-1, 3) / scale)
    corner["normal"] = np.round(normals.reshape(-1, 3) * 127)
    corner["sheet"] = np.repeat(np.searchsorted(used, mesh.sheet), 3)
    corner["spot"] = np.clip(np.round(mesh.spots.reshape(-1, 2) * 32767), 0, 65535)
    corner["row"] = np.repeat(mesh.row, 3)
    header = json.dumps({"scale": scale, "size": size, "sheets": spots, "low": low.round(2).tolist(),
                         "high": high.round(2).tolist()}, separators=(",", ":")).encode()
    header += b" " * (-(len(header) + 4) % 4)
    path.with_suffix(".bin").write_bytes(struct.pack("<I", len(header)) + header + corner.tobytes())


def look_from(mesh, turn, tilt):
    """The same model seen from another side: x to the right, y up, z towards the viewer"""
    ct, st, ci, si = (f(a) for a in (turn, tilt) for f in (math.cos, math.sin))

    def seen(p):
        x, y, z = p[..., 0], p[..., 1], p[..., 2]
        side, deep = x * ct + z * st, z * ct - x * st
        return np.stack([side, y * ci - deep * si, y * si + deep * ci], -1)
    return replace(mesh, places=seen(mesh.places), normals=seen(mesh.normals))
