"""The item box of the player's house, taken from the village's model on the disc, for the Gathering Hall.

The model stays on your disc: only the build reads it. The format is in docs/SPEC.md, section 4.
"""
import math
import struct
from collections import defaultdict

MODEL, TEXTURES = 5425, 5426      # DATA.BIN entries of the village
BLOCK, PART, TEXTURE = 5, 1, 13   # the box shares these with other wooden things of the house
MIDDLE = (1908.7, 1213.1)         # x, z in the village's model
FRONT = (1950.0, 1160.0)          # where the player stands to open it
NEAR, TOP = 190, 160              # nothing farther away or higher belongs to it
UNIT = 256                        # places are 16 bits: 32768 is this many units
VERTEX = "<2HH3h"                 # texture place, colour, place
TEXTURE_BYTES, COLOURS_BYTES = 128 * 128 // 2, 32


def _vertices(model):
    """Triangles of the part, each three (u, v, colour, (x, y, z)), and the texture scale of the block."""
    scale = struct.unpack_from("<3f", model, 16)
    o = 0x20
    for _ in range(BLOCK):
        o += struct.unpack_from("<I", model, o + 4)[0]
    texture_scale = struct.unpack_from("<2f", model, o + 8)
    p = o + 16
    for _ in range(2):            # commands and materials: a count, then words
        p += 4 + 4 * struct.unpack_from("<I", model, p)[0]
    for _ in range(PART):
        p += struct.unpack_from("<I", model, p + 4)[0]
    base = pc = p + 16
    vertices = indices = 0
    triangles = []
    while True:                   # the GPU commands of the part
        word = struct.unpack_from("<I", model, pc)[0]
        pc += 4
        command, value = word >> 24, word & 0xFFFFFF
        if command == 0x01:
            vertices = base + value
        elif command == 0x02:
            indices = base + value
        elif command == 0x12 and value & 0x1FFF != 0x111A:
            raise ValueError("unexpected vertex format 0x%X" % value)
        elif command == 0x04:
            count, kind = value & 0xFFFF, value >> 16
            corners = []
            for i in struct.unpack_from("<%dH" % count, model, indices):
                u, v, colour, *place = struct.unpack_from(VERTEX, model, vertices + 12 * i)
                corners.append((u, v, colour, tuple(q * s / 32768 for q, s in zip(place, scale))))
            indices += 2 * count
            steps = range(0, count - 2, 3) if kind == 3 else range(count - 2)
            triangles += [corners[i:i + 3] for i in steps]
        elif command == 0x0B:
            return triangles, texture_scale


def _pieces(triangles):
    """Triangles that share corners, together."""
    parent = {}

    def root(a):
        while parent.setdefault(a, a) != a:
            a = parent[a]
        return a

    def key(corner):
        return tuple(round(q) for q in corner[3])

    for t in triangles:
        for corner in t[1:]:
            parent[root(key(corner))] = root(key(t[0]))
    pieces = defaultdict(list)
    for t in triangles:
        pieces[root(key(t[0]))].append(t)
    return pieces.values()


def _axes():
    """Right and front of the box, as x and z."""
    # its long side, from the mat's corners: the box stands at an angle in the house
    x, z = FRONT[0] - MIDDLE[0], FRONT[1] - MIDDLE[1]
    length = math.hypot(x, z)
    front = (x / length, z / length)
    return (front[1], -front[0]), front


def read(databin):
    """(bytes, equs for the assembler): texture, its colours, vertices, triangles."""
    triangles, texture_scale = _vertices(databin.read(MODEL))
    right, front = _axes()

    def turned(place):
        x, z = place[0] - MIDDLE[0], place[2] - MIDDLE[1]
        return x * right[0] + z * right[1], place[1], x * front[0] + z * front[1]

    kept = []
    for piece in _pieces([t for t in triangles if len({c[3] for c in t}) == 3 and
                          all(math.dist((c[3][0], c[3][2]), MIDDLE) < NEAR and c[3][1] < TOP for c in t)]):
        places = [turned(c[3]) for t in piece for c in t]
        middle = [(min(q) + max(q)) / 2 for q in zip(*places)]
        if abs(middle[0]) < LONG / 2 and abs(middle[2]) < DEEP / 2:
            kept += piece
    numbers, vertices, order = {}, b"", []
    for t in kept:
        for u, v, colour, place in t:
            data = struct.pack(VERTEX, u, v, colour, *(round(q * 32768 / UNIT) for q in turned(place)))
            if data not in numbers:
                numbers[data] = len(numbers)
                vertices += data
            order.append(numbers[data])

    textures = databin.read(TEXTURES)
    o = 16
    for _ in range(TEXTURE):
        o += struct.unpack_from("<I", textures, o)[0]
    kind, = struct.unpack_from("<I", textures, o + 24)
    size = struct.unpack_from("<2H", textures, o + 28)
    pixels = textures[o + 32:o + 32 + TEXTURE_BYTES]
    colours = o + 32 + TEXTURE_BYTES
    if kind != 4 or size != (128, 128) or struct.unpack_from("<4I", textures, colours)[2:] != (1, 16):
        raise ValueError("unexpected texture")
    data = pixels + textures[colours + 16:colours + 16 + COLOURS_BYTES] + vertices
    return data + struct.pack("<%dH" % len(order), *order), equs(len(numbers), len(order), texture_scale)


LONG, DEEP = 215, 130             # what is inside this belongs to the box


def equs(vertices, corners, texture_scale=(1.0, 1.0)):
    def command(op, value):       # a float as the GPU takes it, without its last 8 bits
        return op << 24 | struct.unpack("<I", struct.pack("<f", value))[0] >> 8

    return {"CHEST_VERTICES": vertices, "CHEST_CORNERS": corners,
            "CHEST_U_SCALE": command(0x48, texture_scale[0]), "CHEST_V_SCALE": command(0x49, texture_scale[1])}
