"""How much damage each part of the large monsters takes, and a drawing of each monster made of these parts,
for the Weakness tab of the drop list (asm/weakness.asm).

The drawings are made from the models on your disc. A hurtbox belongs to a joint of the skeleton and says
which row of the hitzone table counts, so each triangle gets the row of the nearest one.
"""
import heapq
import math
import struct
from concurrent.futures import ProcessPoolExecutor

from gamefiles import SECTOR
import events

TASK_ENTRY, TASK_BASE = 52, 0x098D4F80
HITZONES, HURTBOXES, RECORD = 0x099FF1D8, 0x099FF120, 400   # pointers, in a record per monster
# s16 each: limit (-1 immune), frames until some of it fades, how much, frames it lasts, how much the limit rises
# each time (4 times at most). Poison has two more before the duration and the rise: damage, and frames between.
PARALYSIS, SLEEP, TRANQUILIZER, POISON = 0x099FF1DC, 0x099FF1E6, 0x099FF1F0, 0x099FF1FA
RISES = 4
ROWS = 7
COLUMNS = ("cut", "impact", "shot", "fire", "water", "thunder", "dragon")

# DATA.BIN: model, skeleton, textures of each monster, by ID
MODELS = 5474
MODEL_ORDER = (*range(1, 27), 29, 30, 32, 33, *range(35, 51))
SAME_MODEL = {27: 16, 28: 13, 31: 30}
# The variants look the same but for their colours.
DRAWN_AS = {36: 2, 37: 1, 38: 6, 39: 20, 41: 11, 42: 1, 43: 14, 44: 26, 45: 15, 46: 21, 47: 17, 49: 11, 50: 7}

NAMES = ("", "Head", "Neck", "Back", "Belly", "Tail", "Wings", "Legs", "Body", "Fins", "Horn", "Chest",
         "Back, tail", "Upper back", "Upper legs")
WYVERN = ("Head", "Neck", "Back", "Belly", "Tail", "Wings", "Legs")
ROW_NAMES = {
    2: ("Head", "Neck", "Back, tail", "Belly", "", "Wings", "Legs"),
    7: ("Head", "Neck", "Upper legs", "Upper back", "Back, tail", "Belly", "Legs"),
    8: ("Head", "Neck", "Back", "Belly", "Tail", "Fins", "Legs"),
    21: ("Head", "Neck", "Back", "Belly", "Tail", "Fins", "Legs"),
    14: ("Head", "Neck", "Body", "Belly", "Tail", "Wings", "Legs"),
    26: ("Head", "Neck", "Body", "Belly", "Tail", "Wings", "Legs"),
    15: ("Head", "Neck", "Body", "", "Tail", "Wings", "Legs"),
    20: ("Head", "Neck", "Body", "", "Tail", "Wings", "Legs"),
    17: ("Head", "Neck", "Back", "Chest", "Tail", "Wings", "Legs"),
    22: ("Head", "Neck", "Back", "Chest", "Tail", "Wings", "Legs"),
    33: ("Head", "Body", "Horn", "", "", "", ""),
    16: ("Body", "", "", "", "", "", ""), 13: ("Body", "", "", "", "", "", ""), 30: ("Body", "", "", "", "", "", "")}
# When the second table counts. 17 and 47: chest broken (0x09915838); 36: 20% to 50% of its health (0x09931400)
SECOND = {17: "broken", 47: "broken", 36: "hardened"}

WIDTH, HEIGHT, FINER = 152, 98, 3
PICTURE = 4 * SECTOR
MOST = (PICTURE - 4) // 6         # corners and triangles together
RECORD_SIZE = 64
STATUS_AT, STATUS_SIZE = 0x740, 10   # after the records, by ID
NUMBERS = 0x940                    # how much of the first two sectors the game reads
OFFSET = events.OFFSET + len(events.TEXTS) * events.SIZE    # in the ISO, after the event quests
STUMP = {21: -530}                # where the tail ends that is cut off there; others: the last corner
WINGS_UP, WINGS_OUT = math.radians(60), math.radians(-35)
TURN, TILT = math.radians(-62), math.radians(18)
LIGHT = (-0.353, 0.756, 0.554)


class Monsters:
    def __init__(self, databin):
        self.task = databin.read(TASK_ENTRY)
        self.models = [databin.read(MODELS + i) for i in range(3 * len(MODEL_ORDER)) if i % 3 < 2]

    def at(self, address, form):
        return struct.unpack_from("<" + form, self.task, address - TASK_BASE)

    def hitzones(self, monster):
        """[table], each 7 rows of COLUMNS. The game's rows start with a number that is not a kind of damage."""
        tables = self.at(self.at(HITZONES + RECORD * monster, "I")[0], "%dI" % (2 if monster in SECOND else 1))
        return [[self.at(table + 8 * row, "8B")[1:] for row in range(ROWS)] for table in tables]

    def statuses(self, monster):
        """{status: None if immune, or a dict}. Times in seconds."""
        found = {}
        for name, table in (("poison", POISON), ("paralysis", PARALYSIS), ("sleep", SLEEP)):
            limit, every, fades, *more = self.at(table + RECORD * monster, "7h" if name == "poison" else "5h")
            damage, lasts, between, rise = more if name == "poison" else (0, more[0], 1, more[1])
            found[name] = None if limit <= 0 else {
                "limit": limit, "rise": rise, "highest_limit": limit + RISES * rise, "seconds": lasts // 30,
                "fades_per_minute": 1800 // every * fades}
            if damage and found[name]:
                found[name]["damage"] = (lasts + between - 2) // between * damage
        found["capture"] = self.at(TRANQUILIZER + RECORD * monster, "h")[0] > 0
        return found

    def status_bytes(self, monster):
        """For poison, paralysis, sleep: limit, rise and duration, all / 5; then poison's damage in 5 seconds,
        + 0x80 if the monster can be captured."""
        found, out = self.statuses(monster), b""
        for name in ("poison", "paralysis", "sleep"):
            status = found[name] or dict(limit=0, rise=0, seconds=0)
            numbers = [status[k] for k in ("limit", "rise", "seconds")]
            assert not any(n % 5 for n in numbers)
            out += bytes(n // 5 for n in numbers)
        poison = found["poison"]
        each = poison["damage"] * 5 // poison["seconds"] if poison else 0
        assert each < 0x80 and (not poison or each * poison["seconds"] // 5 == poison["damage"])
        return out + bytes([each | found["capture"] << 7])

    def hurtboxes(self, monster):
        """[(joint, row, part, radius, from, to)]"""
        found, o = [], self.at(HURTBOXES + RECORD * monster, "I")[0]
        while self.at(o, "h")[0] >= 0:
            joint, long, row, part = self.at(o, "4h")
            radius, *ends = self.at(o + 12, "7f")
            found.append((joint, row, part, radius, ends[:3], ends[3:] if long else ends[:3]))
            o += 40
        return found

    def look(self, monster):
        return DRAWN_AS.get(monster, SAME_MODEL.get(monster, monster))

    def row_names(self, monster):
        return ROW_NAMES.get(self.look(monster), WYVERN)

    def files(self, monster):
        i = 2 * MODEL_ORDER.index(monster)
        return self.models[i], self.models[i + 1]


def triangles(model):
    """[corner x 3], a corner being (place, normal, ((joint, weight), ...))."""
    return [corners for corners, _, _ in surfaces(model)]


def surfaces(model):
    """[(corner x 3, place in the texture x 3, material)]"""
    scale, found, slots = struct.unpack_from("<3f", model, 16), [], [0] * 8
    o = 0x20
    while o + 16 <= len(model):
        kind, parts, size = struct.unpack_from("<2HI", model, o)
        if kind != 3 or not size:
            break
        p = o + 16
        for _ in range(2):        # commands and materials: a count, then words
            count = struct.unpack_from("<I", model, p)[0]
            materials = struct.unpack_from("<%dI" % count, model, p + 4)
            p += 4 + 4 * count
        for _ in range(parts):
            _, part_size, material, joints = struct.unpack_from("<4I", model, p)
            pc = p + 16
            for _ in range(joints):   # these stay for the next parts
                slot, joint = struct.unpack_from("<2I", model, pc)
                slots[slot] = joint
                pc += 8
            base = pc
            while True:           # the GPU commands of the part
                word, = struct.unpack_from("<I", model, pc)
                pc += 4
                command, value = word >> 24, word & 0xFFFFFF
                if command == 0x01:
                    vertices = base + value
                elif command == 0x02:
                    indices = base + value
                elif command == 0x12:
                    if value & 0x7FF != 0x522 or value >> 11 & 3 not in (1, 2):
                        raise ValueError("unexpected vertex format 0x%X" % value)
                    weights, wide = (value >> 14 & 7) + 1, value >> 11 & 3
                elif command == 0x04:
                    count, corners, spots = value & 0xFFFF, [], []
                    for i in struct.unpack_from("<%d%s" % (count, " BH"[wide]), model, indices):
                        v = vertices + (2 * weights + 14) * i
                        held = struct.unpack_from("<%dH" % weights, model, v)
                        spots.append(tuple(q / 32768 for q in struct.unpack_from("<2H", model, v + 2 * weights)))
                        normal = struct.unpack_from("<3b", model, v + 2 * weights + 4)
                        place = struct.unpack_from("<3h", model, v + 2 * weights + 8)
                        corners.append((tuple(q * s / 32768 for q, s in zip(place, scale)), normal,
                                        tuple((slots[s], w) for s, w in enumerate(held) if w)))
                    indices += count * wide
                    steps = range(0, count - 2, 3) if value >> 16 == 3 else range(count - 2)
                    found += [(corners[i:i + 3], spots[i:i + 3], materials[material]) for i in steps]
                elif command == 0x0B:
                    break
            p += part_size
        o += size
    return found


def skeleton(data):
    """{joint: parent}, {joint: place}"""
    parents, steps, o = {}, {}, 12
    while o + 12 <= struct.unpack_from("<I", data, 8)[0]:
        kind, _, size = struct.unpack_from("<3I", data, o)
        if kind == 0x40000001:
            joint, parent = struct.unpack_from("<2i", data, o + 12)
            parents[joint], steps[joint] = parent, struct.unpack_from("<3f", data, o + 60)
        o += size

    def place(joint):
        here = steps[joint]
        if parents[joint] in steps:
            here = tuple(a + b for a, b in zip(here, place(parents[joint])))
        return here

    return parents, {joint: place(joint) for joint in steps}


def chain(parents, joint):
    while joint in parents:
        yield joint
        joint = parents[joint]


def held_by(corner):
    return max(corner[2], key=lambda w: w[1])[0]


def attach_tail(mesh, parents, end=None):
    """The end of a tail that can be cut off is a model of its own, at the middle. Move it to the tail."""
    loose = {j for j in parents if 2 not in chain(parents, j)}
    tip = [c for t in mesh for c in t if held_by(c) in loose]
    if not tip:
        return mesh, None
    rest = [c for t in mesh for c in t if held_by(c) not in loose]
    end = end or min(c[0][2] for c in rest if abs(c[0][0]) < 60)
    start = max(c[0][2] for c in tip)
    stump = [c[0][1] for c in rest if abs(c[0][0]) < 60 and abs(c[0][2] - end) < 40]
    front = [c[0][1] for c in tip if c[0][2] > start - 40]
    up, back = sum(stump) / len(stump) - sum(front) / len(front), end + 15 - start
    last = min((j for j in parents if j not in loose), key=lambda j: -len(list(chain(parents, j))))

    def moved(corner):
        x, y, z = corner[0]
        return ((x, y + up, z + back), corner[1], ((-1, 1),))

    return [[moved(c) for c in t] if held_by(t[0]) in loose else t for t in mesh], last


def rows_of(mesh, parents, places, boxes):
    """The hitzone row of each triangle."""
    def limb(joint):              # the first joint of the wing or leg it is in, or 0
        found = 0
        for j in chain(parents, joint):
            if abs(places[j][0]) >= 5:
                found = j
        return found

    balls = []
    for joint, row, part, radius, a, b in boxes:
        if joint in places and joint > 1 and radius:    # 1 stands on the ground
            here = places[joint]
            start = tuple(p + q for p, q in zip(here, a))
            along = tuple(q - p for p, q in zip(a, b))
            balls.append((limb(joint), row, radius, start, along, sum(q * q for q in along)))
    limbs = {ball[0] for ball in balls}
    out = []
    for t in mesh:
        middle = [sum(c[0][i] for c in t) / 3 for i in range(3)]
        joint = held_by(t[0])
        own = limb(joint) if joint in places else 0
        best, row = 1e9, 0
        for where, r, radius, start, along, length in balls:
            if where != own and own in limbs and where:
                continue
            d = [m - s for m, s in zip(middle, start)]
            k = min(1, max(0, sum(p * q for p, q in zip(d, along)) / length)) if length else 0
            away = math.sqrt(sum((p - k * q) ** 2 for p, q in zip(d, along))) - radius
            if away < 0:
                away = away / radius * 60
            if away < best:
                best, row = away, r
        out.append(row)
    return out


def pose(mesh, parents, places, monster):
    """The wings up, their outer half a bit down again."""
    wings = {2: ((32, 33, 1), (38, 39, -1)), 7: (), 33: ()}.get(
        monster, ((4, 6, 1), (10, 12, -1)) if len(places) >= 47 else ())
    moves = {}
    for shoulder, elbow, side in wings:
        first, both = WINGS_UP * side, (WINGS_UP + WINGS_OUT) * side
        sx, sy, _ = places[shoulder]
        ex, ey, _ = places[elbow]
        new = (sx + (ex - sx) * math.cos(first) - (ey - sy) * math.sin(first),
               sy + (ex - sx) * math.sin(first) + (ey - sy) * math.cos(first))
        for joint in places:
            above = list(chain(parents, joint))
            if elbow in above:
                moves[joint] = (both, (ex, ey), new)
            elif shoulder in above:
                moves[joint] = (first, (sx, sy), (sx, sy))

    def moved(corner):
        place, normal, held = corner
        if not any(j in moves for j, _ in held):
            return corner
        total = sum(w for _, w in held)
        at, to = [0, 0], [0, 0]
        for joint, w in held:
            angle, (ax, ay), (bx, by) = moves.get(joint, (0, (0, 0), (0, 0)))
            c, s, w = math.cos(angle), math.sin(angle), w / total
            x, y = place[0] - ax, place[1] - ay
            at[0] += w * (bx + x * c - y * s)
            at[1] += w * (by + x * s + y * c)
            to[0] += w * (normal[0] * c - normal[1] * s)
            to[1] += w * (normal[0] * s + normal[1] * c)
        return (at[0], at[1], place[2]), (to[0], to[1], normal[2]), held

    return [[moved(c) for c in t] for t in mesh]


def project(mesh, rows):
    """nodes [[x, y, depth, light]], y down and in pixels; faces [(node, node, node, row)]"""
    ct, st, ci, si = math.cos(TURN), math.sin(TURN), math.cos(TILT), math.sin(TILT)

    def seen(p):
        x, z = p[0] * ct + p[2] * st, p[2] * ct - p[0] * st
        return x, z * si - p[1] * ci, p[1] * si + z * ci

    ids, nodes, normals, faces = {}, [], [], []
    for t, row in zip(mesh, rows):
        corners = [seen(c[0]) for c in t]
        (ax, ay, _), (bx, by, _), (cx, cy, _) = corners
        if (bx - ax) * (cy - ay) == (by - ay) * (cx - ax):
            continue
        face = []
        for c, place in zip(t, corners):
            key = tuple(round(q, 1) for q in c[0])
            if key not in ids:
                ids[key] = len(nodes)
                nodes.append(list(place))
                normals.append([0, 0, 0])
            x, y, z = seen(c[1])
            side = -1 if z < 0 else 1       # wings have one side in the model, but are seen from both
            normals[ids[key]] = [a + side * b for a, b in zip(normals[ids[key]], (x, y, z))]
            face.append(ids[key])
        if len(set(face)) == 3:
            faces.append((*face, row))
    low, high = [min(q) for q in zip(*nodes)], [max(q) for q in zip(*nodes)]
    scale = min((WIDTH - 2) / (high[0] - low[0]), (HEIGHT - 2) / (high[1] - low[1]))
    for node, normal in zip(nodes, normals):
        length = math.sqrt(sum(q * q for q in normal)) or 1
        lit = max(0, 0.35 + 0.65 * sum(p * q for p, q in zip(normal, LIGHT)) / length)
        near = (node[2] - low[2]) / (high[2] - low[2])
        node[:] = [(node[0] - (low[0] + high[0]) / 2) * scale + WIDTH / 2,
                   (node[1] - (low[1] + high[1]) / 2) * scale + HEIGHT / 2,
                   node[2] * scale, min(1, (0.34 + 0.82 * lit) * (0.74 + 0.26 * near))]
    return nodes, faces


def dots(nodes, face):
    """(place in the picture FINER times as large, depth) of each pixel of a triangle"""
    (ax, ay, az, _), (bx, by, bz, _), (cx, cy, cz, _) = [nodes[n] for n in face[:3]]
    f, wide = FINER, WIDTH * FINER
    area = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
    if abs(area) < 1e-9:
        return
    for y in range(max(0, int(min(ay, by, cy) * f)), min(HEIGHT * f - 1, int(max(ay, by, cy) * f)) + 1):
        py = (y + 0.5) / f - cy
        for x in range(max(0, int(min(ax, bx, cx) * f)), min(wide - 1, int(max(ax, bx, cx) * f)) + 1):
            px = (x + 0.5) / f - cx
            p = ((by - cy) * px + (cx - bx) * py) / area
            q = ((cy - ay) * px + (ax - cx) * py) / area
            if p >= 0 and q >= 0 and p + q <= 1:
                yield y * wide + x, p * az + q * bz + (1 - p - q) * cz


def visible(nodes, faces):
    top = {}
    for i, face in enumerate(faces):
        for dot, z in dots(nodes, face):
            if dot not in top or z > top[dot][0]:
                top[dot] = z, i
    return [faces[i] for i in sorted({i for _, i in top.values()})]


def simplify(nodes, faces):
    """Removes the nodes that matter least until the drawing fits, each by moving it to a neighbour."""
    around, faces = {}, {i: face for i, face in enumerate(faces)}
    for i, face in faces.items():
        for n in face[:3]:
            around.setdefault(n, set()).add(i)

    def area(a, b, c):
        return (nodes[b][0] - nodes[a][0]) * (nodes[c][1] - nodes[a][1]) - \
               (nodes[b][1] - nodes[a][1]) * (nodes[c][0] - nodes[a][0])

    def cheapest(n):
        """(cost, node to move to)"""
        mine, count = [faces[i] for i in around[n]], {}
        for face in mine:
            for other in face[:3]:
                if other != n:
                    count.setdefault(other, []).append(face[3])
        border = {o for o, r in count.items() if len(r) == 1 or len(set(r)) > 1}    # of the drawing or a part
        best = (1e9, None)
        if border and len(border) != 2:
            return best
        x, y, _, light = nodes[n]
        for other in border or count:
            ox, oy, _, olight = nodes[other]
            length = math.hypot(ox - x, oy - y)
            cost = 0.25 * length + 1.5 * length * abs(olight - light)
            if border:                      # how far the border moves
                ex, ey = nodes[next(o for o in border if o != other)][:2]
                line = math.hypot(ox - ex, oy - ey)
                cost += 3 * (abs((ox - ex) * (y - ey) - (oy - ey) * (x - ex)) / line if line > 1e-6 else 9)
            if cost >= best[0]:
                continue
            for face in mine:
                if other not in face[:3]:
                    new = area(*(other if q == n else q for q in face[:3]))
                    if new * area(*face[:3]) <= 0 or abs(new) < 1e-4:
                        break
            else:
                best = cost, other
        return best

    heap = [(cheapest(n)[0], n) for n in around]
    heapq.heapify(heap)
    turn = 0
    while heap:
        if turn % 8 == 0 and len({(n, f[3]) for f in faces.values() for n in f[:3]}) + len(faces) <= MOST:
            break
        turn += 1
        cost, n = heapq.heappop(heap)
        if not around.get(n):
            continue
        now, other = cheapest(n)
        if other is None:
            continue
        if now > cost + 1e-9:
            heapq.heappush(heap, (now, n))
            continue
        near = set()
        for i in list(around.pop(n)):
            face = faces[i]
            near.update(face[:3])
            if other in face[:3]:
                del faces[i]
                for q in face[:3]:
                    if q != n:
                        around[q].discard(i)
            else:
                faces[i] = (*(other if q == n else q for q in face[:3]), face[3])
                around[other].add(i)
        for q in near - {n}:
            if around.get(q):
                heapq.heappush(heap, (cheapest(q)[0], q))
    return list(faces.values())


def back_to_front(nodes, faces):
    """An order to draw them in without looking at the depth."""
    layers = {}
    for i, face in enumerate(faces):
        for dot, z in dots(nodes, face):
            layers.setdefault(dot, []).append((z, i))
    after, waits = [set() for _ in faces], [0] * len(faces)
    for layer in layers.values():
        layer.sort()
        for (_, a), (_, b) in zip(layer, layer[1:]):
            if b not in after[a]:
                after[a].add(b)
                waits[b] += 1
    depth = [sum(nodes[n][2] for n in face[:3]) for face in faces]
    left, order = set(range(len(faces))), []
    ready = [(depth[i], i) for i in left if not waits[i]]
    heapq.heapify(ready)
    while left:
        i = heapq.heappop(ready)[1] if ready else min(left, key=lambda i: (waits[i], depth[i]))  # a circle
        if i not in left:
            continue
        left.remove(i)
        order.append(faces[i])
        for b in after[i]:
            waits[b] -= 1
            if not waits[b] and b in left:
                heapq.heappush(ready, (depth[b], b))
    return order


def picture(monsters, monster):
    """u16 corners, u16 triangles; per corner s16 x, y in 1/64 pixels, u8 row, u8 light; 3 u16 per triangle"""
    model, bones = monsters.files(monster)
    parents, places = skeleton(bones)
    mesh, last = attach_tail(triangles(model), parents, STUMP.get(monster))
    rows = rows_of(mesh, parents, places, monsters.hurtboxes(monster))
    nodes, faces = project(pose(mesh, parents, places, monster), rows)
    faces = back_to_front(nodes, simplify(nodes, visible(nodes, faces)))
    corners = {}
    numbers = [corners.setdefault((n, face[3]), len(corners)) for face in faces for n in face[:3]]
    data = struct.pack("<2H", len(corners), len(faces))
    for n, row in corners:
        x, y, _, light = nodes[n]
        data += struct.pack("<2h2B", round(x * 64), round(y * 64), row, round(light * 255))
    data += struct.pack("<%dH" % len(numbers), *numbers)
    assert len(data) <= PICTURE, monster
    return data + bytes(PICTURE - len(data))


def best_elements(table, names):
    """Of fire, water, thunder, dragon: those that do the most over all parts, or none."""
    sums = [sum(row[3 + i] for row, name in zip(table, names) if name) for i in range(4)]
    return [i for i in range(4) if sums[i] and sums[i] == max(sums)]


def build(databin, large):
    """What goes on the disc: two sectors of numbers, then the pictures. Record 0 is a byte per ID instead: the
    number of its record, + 0x80 if the next one is its other state."""
    monsters, index, records, pictures = Monsters(databin), bytearray(RECORD_SIZE), [b""], []
    for monster in sorted(large):
        names, look = monsters.row_names(monster), monsters.look(monster)
        if look not in pictures:
            pictures.append(look)
        used = {row for _, row, _, radius, _, _ in monsters.hurtboxes(monster) if radius}
        assert used == {i for i, name in enumerate(names) if name}, (monster, used)
        tables = monsters.hitzones(monster)
        made = []
        for table in tables:
            made.append(struct.pack("<2B7B3x49B3x", pictures.index(look), sum(1 << i for i in best_elements(table, names)),
                                    *(NAMES.index(name) for name in names), *(v for row in table for v in row)))
        if len(made) == 1 and made[0] in records:
            index[monster] = records.index(made[0])
        else:
            index[monster] = len(records) | (0x80 if len(made) > 1 else 0)
            records += made
    data = bytes(index) + b"".join(records)
    assert len(data) == STATUS_AT
    data += b"".join(monsters.status_bytes(m) if m in large else bytes(STATUS_SIZE) for m in range(max(large) + 1))
    assert len(data) <= NUMBERS and PICTURE % SECTOR == 0
    data += bytes(2 * SECTOR - len(data))
    with ProcessPoolExecutor(4) as pool:
        return data + b"".join(pool.map(picture, [monsters] * len(pictures), pictures))


def path(data):
    return "disc0:/sce_lbn0x%X_size0x%X" % (OFFSET // SECTOR, len(data))
