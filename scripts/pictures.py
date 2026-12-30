"""Pictures of the game's models for the website, with their textures: scripts/export_web.py uses it.

Next to each picture goes a map of the same size that says which row of the hitzone table each pixel belongs to.
"""
import struct

import numpy as np
from PIL import Image

import weakness

FINER, MARGIN = 2, 12
LIGHT = np.array((-0.353, 0.756, 0.554))
INDEXED_4, INDEXED_8 = 4, 5
SAME_MODEL = {**weakness.SAME_MODEL, 34: 8}     # Cephalos have no model of their own either
STUMP = {21: -440}          # closer than in the small drawings of the game, where the gap does not show


def colours(data, form, count):
    if form == 3:
        return np.frombuffer(data, "u1", count * 4).reshape(-1, 4)
    v = np.frombuffer(data, "<u2", count).astype(int)
    if form == 2:
        return np.stack([(v >> s & 15) * 17 for s in (0, 4, 8, 12)], 1).astype("u1")
    if form == 1:
        return np.stack([*((v >> s & 31) * 255 // 31 for s in (0, 5, 10)), (v >> 15) * 255], 1).astype("u1")
    return np.stack([(v & 31) * 255 // 31, (v >> 5 & 63) * 255 // 63, (v >> 11) * 255 // 31, v * 0 + 255], 1).astype("u1")


def textures(data):
    """[array of height x width x RGBA]. The PSP keeps them in blocks of 16 bytes x 8 lines."""
    assert data[:4] == b".TMH"
    found, o = [], 16
    for _ in range(struct.unpack_from("<I", data, 8)[0]):
        size, = struct.unpack_from("<I", data, o)
        block, _, form, width, height = struct.unpack_from("<3I2H", data, o + 16)
        assert form in (INDEXED_4, INDEXED_8)
        row = width if form == INDEXED_8 else width // 2
        dots = np.frombuffer(data, "u1", row * height, o + 32).reshape(height // 8, row // 16, 8, 16)
        dots = dots.transpose(0, 2, 1, 3).reshape(height, row)
        if form == INDEXED_4:
            dots = np.stack([dots & 15, dots >> 4], 2).reshape(height, width)
        table = o + 16 + block
        length, _, palette = struct.unpack_from("<3I", data, table)
        count = (length - 16) // (4 if palette == 3 else 2)
        found.append(colours(data[table + 16:table + length], palette, count)[dots])
        o += size
    return found


def material_textures(model):
    """The texture of each material. They follow the parts of the model."""
    o = 0x20
    while struct.unpack_from("<H", model, o)[0] == 3 and struct.unpack_from("<I", model, o + 4)[0]:
        o += struct.unpack_from("<I", model, o + 4)[0]
    kind, count = struct.unpack_from("<2H", model, o)
    assert kind == 6
    return [struct.unpack_from("<I", model, o + 8 + 20 * i + 16)[0] for i in range(count)]


def smooth(places, normals):
    """One normal for all corners at the same place."""
    _, same = np.unique(np.round(places.reshape(-1, 3), 1), axis=0, return_inverse=True)
    same = same.reshape(-1)
    total = np.zeros((same.max() + 1, 3))
    np.add.at(total, same, normals.reshape(-1, 3))
    total /= np.linalg.norm(total, axis=1, keepdims=True) + 1e-9
    return total[same].reshape(-1, 3, 3)


def draw(mesh, size, margin=MARGIN, finer=FINER):
    """(picture, map) of a models.Mesh, seen from z: RGBA, and a grey image with its rows, 0 being the background"""
    places = mesh.places
    normals = smooth(places, np.where(mesh.normals[..., 2:] < 0, -mesh.normals, mesh.normals))
    wide, high = (q * finer for q in size)
    low, top = places.reshape(-1, 3).min(0), places.reshape(-1, 3).max(0)
    scale = min((wide - 2 * margin) / (top[0] - low[0]), (high - 2 * margin) / (top[1] - low[1]))
    middle = (low + top) / 2
    px = (places[..., 0] - middle[0]) * scale + wide / 2
    py = (middle[1] - places[..., 1]) * scale + high / 2

    colour, depth = np.zeros((high, wide, 4), "f4"), np.full((high, wide), -1e9)
    zones = np.zeros((high, wide), "u1")
    for i in range(len(places)):
        (ax, bx, cx), (ay, by, cy) = px[i], py[i]
        area = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
        if abs(area) < 1e-6:
            continue
        x0, x1 = max(0, int(min(ax, bx, cx))), min(wide, int(max(ax, bx, cx)) + 2)
        y0, y1 = max(0, int(min(ay, by, cy))), min(high, int(max(ay, by, cy)) + 2)
        x, y = np.meshgrid(np.arange(x0, x1) + 0.5 - cx, np.arange(y0, y1) + 0.5 - cy)
        p = ((by - cy) * x + (cx - bx) * y) / area
        q = ((cy - ay) * x + (ax - cx) * y) / area
        share = np.stack([p, q, 1 - p - q], -1)
        near = share @ places[i, :, 2]
        window = np.s_[y0:y1, x0:x1]
        inside = (share >= -1e-6).all(-1) & (near > depth[window])
        if not inside.any():
            continue
        dots = sample(mesh.sheets[mesh.sheet[i]], share[inside] @ mesh.spots[i])
        solid = dots[:, 3] > 100
        inside[inside] = solid
        lit = np.clip((share[inside] @ normals[i]) @ LIGHT, 0, 1)
        dots = dots[solid]
        dots[:, :3] *= (0.62 + 0.85 * lit)[:, None]
        dots[:, 3] = 255
        colour[window][inside] = dots
        depth[window][inside] = near[inside]
        zones[window][inside] = mesh.row[i]
    alpha = colour[..., 3:] / 255
    small = lambda a: a.reshape(size[1], finer, size[0], finer, -1).mean((1, 3))
    cover = small(alpha)
    rgb = small(np.clip(colour[..., :3], 0, 255) * alpha) / np.maximum(cover, 1e-6)
    image = np.concatenate([rgb, cover * 255], -1).round().astype("u1")
    return Image.fromarray(image, "RGBA"), Image.fromarray(zones[::finer, ::finer], "L")


def sample(sheet, spots):
    """The colours at these places of a texture, blended between its dots."""
    high, wide = sheet.shape[:2]
    x, y = spots[:, 0] * wide - 0.5, spots[:, 1] * high - 0.5
    left, up = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = (x - left)[:, None], (y - up)[:, None]
    dot = lambda dx, dy: sheet[(up + dy) % high, (left + dx) % wide].astype("f4")
    return (dot(0, 0) * (1 - fx) + dot(1, 0) * fx) * (1 - fy) + (dot(0, 1) * (1 - fx) + dot(1, 1) * fx) * fy
