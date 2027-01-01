"""The quest board of the Gathering Hall, taken from the hall's model on the disc, for the village (asm/village.asm).

The model stays on your disc: only the build reads it. The format is in docs/SPEC.md, section 4.
"""
import struct
from chest import VERTEX

MODEL, TEXTURES = 5223, 5224      # DATA.BIN entries of the hall
PARTS = ((3, 3), (3, 0), (6, 4), (6, 0), (4, 3))    # block and part: the board, its top, the skull, the notes, the loose sheets
SHEETS = (4, 3)                   # that part has other things too: only what hangs on the board counts
BOX = ((5340, 5710), (15, 425), (4335, 4540))   # nothing outside belongs to it
MIDDLE = (5525, 25, 4455)         # x, floor, z in the hall's model
UNIT = 512                        # places are 16 bits: 32768 is this many units
FLAT = 0.7                        # the bench is less deep than in the hall: the hunter walks past it
LIGHT = 1.7                       # the hall is darker than the village


def _parts(model):
    """{(block, part): (material, [triangles of three (u, v, colour, place)])}, {block: texture scale}, the textures of the materials"""
    scale = struct.unpack_from("<3f", model, 16)
    parts, scales, block, o = {}, {}, 0, 0x20
    while o + 16 <= len(model):
        kind, count, size = struct.unpack_from("<2HI", model, o)
        if kind != 3 or not size:
            break
        scales[block] = struct.unpack_from("<2f", model, o + 8)
        p = o + 16
        p += 4 + 4 * struct.unpack_from("<I", model, p)[0]
        some, = struct.unpack_from("<I", model, p)
        materials = struct.unpack_from("<%dI" % some, model, p + 4)
        p += 4 + 4 * some
        for part in range(count):
            parts[block, part] = materials[part], _triangles(model, p + 16, scale)
            p += struct.unpack_from("<I", model, p + 4)[0]
        o, block = o + size, block + 1
    table = model.index(b"\x07\0\0\0\x14\0\0\0", struct.unpack_from("<I", model, 12)[0])
    textures = []
    while model[table:table + 8] == b"\x07\0\0\0\x14\0\0\0":
        textures.append(struct.unpack_from("<I", model, table + 16)[0])
        table += 20
    return parts, scales, textures


def _triangles(model, base, scale):
    pc, vertices, indices, wide, triangles = base, 0, 0, 2, []
    while True:                   # the GPU commands of the part
        word, = struct.unpack_from("<I", model, pc)
        pc += 4
        command, value = word >> 24, word & 0xFFFFFF
        if command == 0x01:
            vertices = base + value
        elif command == 0x02:
            indices = base + value
        elif command == 0x12:
            if value & 0x7FF != 0x11A or value >> 11 & 3 not in (1, 2):
                raise ValueError("unexpected vertex format 0x%X" % value)
            wide = value >> 11 & 3
        elif command == 0x04:
            count, kind = value & 0xFFFF, value >> 16
            corners = []
            for i in struct.unpack_from("<%d%s" % (count, "BH"[wide - 1]), model, indices):
                u, v, colour, *place = struct.unpack_from(VERTEX, model, vertices + 12 * i)
                corners.append((u, v, colour, tuple(q * s / 32768 for q, s in zip(place, scale))))
            indices += wide * count
            if kind == 3:
                triangles += [corners[i:i + 3] for i in range(0, count - 2, 3)]
            else:                 # a strip: every other one is turned
                triangles += [[corners[i + (i & 1)], corners[i + 1 - (i & 1)], corners[i + 2]] for i in range(count - 2)]
        elif command == 0x0B:
            return [t for t in triangles if len({c[3] for c in t}) == 3]


def _texture(textures, number):
    """(bits, colours) of a texture of 256 colours, its width and height as powers of 2"""
    o = 16
    for _ in range(number):
        o += struct.unpack_from("<I", textures, o)[0]
    size, _, kind = struct.unpack_from("<3I", textures, o + 16)
    w, h = struct.unpack_from("<2H", textures, o + 28)
    colours = o + 16 + size
    if kind != 5 or size != 16 + w * h or struct.unpack_from("<2I", textures, colours + 8) != (3, 256):
        raise ValueError("unexpected texture")
    return textures[o + 32:o + 32 + w * h], textures[colours + 16:colours + 16 + 1024], w.bit_length() - 1, h.bit_length() - 1


def _bright(colour):
    return sum(min(15, round((colour >> s & 15) * LIGHT)) << s for s in (0, 4, 8)) | colour & 0xF000


def _float(op, value):            # as the GPU takes it, without its last 8 bits
    return op << 24 | struct.unpack("<I", struct.pack("<f", value))[0] >> 8


def read(databin):
    """What asm/village.asm draws: how many parts; for each 8 words: where its texture, colours and corners are (from the start of
    this), how many corners, the size of the texture, its width, its scale (2); vertices last."""
    model, textures = databin.read(MODEL), databin.read(TEXTURES)
    parts, scales, materials = _parts(model)
    numbers, vertices, out = {}, b"", []
    for key in PARTS:
        material, triangles = parts[key]
        if key == SHEETS:
            triangles = [t for t in triangles if all(c[3][0] > 5380 and c[3][1] < 340 and c[3][2] > 4460 for c in t)]
        order = []
        for t in triangles:
            if not all(low <= q <= high for c in t for q, (low, high) in zip(c[3], BOX)):
                continue
            for u, v, colour, (x, y, z) in t:
                place = x - MIDDLE[0], y - MIDDLE[1], (z - MIDDLE[2]) * FLAT
                data = struct.pack(VERTEX, u, v, _bright(colour), *(round(q * 32768 / UNIT) for q in place))
                if data not in numbers:
                    numbers[data] = len(numbers)
                    vertices += data
                order.append(numbers[data])
        out.append((materials[material], scales[key[0]], order))
    head = 4 * (4 + 8 * len(out))
    body, table = b"", []
    for texture, scale, order in out:
        pixels, colours, w, h = _texture(textures, texture)
        at = []
        for data in (pixels, colours, struct.pack("<%dH" % len(order), *order)):
            body += bytes(-(head + len(body)) % 16)
            at.append(head + len(body))
            body += data
        table += [*at, len(order), 0xB8000000 | h << 8 | w, 1 << w, _float(0x48, scale[0]), _float(0x49, scale[1])]
    body += bytes(-(head + len(body)) % 16)
    return struct.pack("<4I", len(out), head + len(body), 0, 0) + struct.pack("<%dI" % len(table), *table) + body + vertices
