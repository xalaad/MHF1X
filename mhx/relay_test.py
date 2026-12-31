"""For both test.py: speaks to the relay behind the own server like PPSSPP does. run(server port, check(name, ok, detail))"""
import socket, struct, time

ANY = b"\0" * 6


def run(port, check, at="127.0.0.1"):
    opened = []

    def link(to, ip):
        s = socket.socket(); s.settimeout(2); s.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1); s.bind((ip, 0)); s.connect((at, to)); opened.append(s)
        return s

    def guest(name, mac, ip, hall="MHPSP000"):
        s = link(port, ip); s.sendall(b"\x01" + mac + name.ljust(128, b"\0") + b"ULUS10084")
        if hall: s.sendall(b"\x02" + hall.encode().ljust(8, b"\0"))
        return s

    def way(kind, mac, own, ip, to=ANY, there=0):
        s = link(port + 1, ip); s.sendall(struct.pack("<i6sxxH6sxxH", kind, mac, own, to, there))
        return s

    def get(s, n):
        got = b""
        while len(got) < n:
            try: m = s.recv(n - len(got))
            except (TimeoutError, ConnectionError): break
            if not m: break
            got += m
        return got

    def gone(s, wait=2.0):
        s.settimeout(wait)
        try: return s.recv(1) == b""
        except TimeoutError: return False
        except ConnectionError: return True

    packet = lambda mac, there, data: struct.pack("<6sxxHI", mac, there, len(data)) + data
    a, b, c, d = (bytes([2, 0, 0, 0, 9, i]) for i in range(1, 5))
    A, B, C = "127.0.0.21", "127.0.0.22", "127.0.0.23"
    ga, gb, gc = guest(b"Ann", a, A), guest(b"Ben", b, B), guest(b"Cid", c, C, "MHPSP001"); time.sleep(.2)

    # Packets
    pa, pb, pc = way(0, a, 100, A), way(0, b, 200, B), way(4, c, 300, C); time.sleep(.2)
    pa.sendall(packet(b, 200, b"hello")); check("relay: a packet arrives with its sender", get(pb, 19) == packet(a, 100, b"hello"))
    m = packet(b, 200, bytes(range(250)) * 8)
    for i in range(0, len(m), 700): pa.sendall(m[i:i + 700]); time.sleep(.02)
    check("relay: in pieces too", get(pb, len(m)) == packet(a, 100, m[14:]))
    pa.sendall(packet(c, 300, b"no") + packet(b, 201, b"no") + packet(d, 1, b"no") + packet(b, 200, b"yes"))
    check("relay: nothing goes to another hall or to nobody", get(pb, 17) == packet(a, 100, b"yes")); pc.settimeout(.3)
    try: check("relay: the other hall heard nothing", pc.recv(1) is None)
    except TimeoutError: check("relay: the other hall heard nothing", True)
    times = []
    for i in range(200):
        t = time.perf_counter(); pa.sendall(packet(b, 200, struct.pack("<I", i) * 50)); x = get(pb, 214); pb.sendall(packet(a, 100, x[14:])); x = get(pa, 214); times.append(time.perf_counter() - t)
        if x[14:18] != struct.pack("<I", i): break
    times.sort(); check(f"relay: 200 times to and fro, {times[100] * 1000:.2f} ms", len(times) == 200 and times[190] < .02, times[190])

    # Connections: the listener is told, accepts, and both get the other's card. What was sent before is kept
    first = way(2, b, 60, B, a, 50); time.sleep(.4); listen = way(1, a, 50, A)           # connects before anybody listens
    card = lambda mac, p: struct.pack("<6sxxH", mac, p)
    check("relay: the listener is told", get(listen, 10) == card(b, 60))
    first.sendall(struct.pack("<I", 5) + b"early"); time.sleep(.1); taken = way(3, a, 50, A, b, 60)
    check("relay: both get the other's card", get(taken, 10) == card(b, 60) and get(first, 10) == card(a, 50))
    check("relay: what was sent early arrives", get(taken, 9) == struct.pack("<I", 5) + b"early")
    big = bytes(range(256)) * 300; taken.sendall(struct.pack("<I", len(big)) + big); check("relay: a large piece", get(first, len(big) + 4)[4:] == big)
    first.close(); check("relay: one end closes the other", gone(taken))

    # Who is not served
    check("relay: a stranger", gone(way(0, d, 1, A), 7))
    check("relay: a guest's address from another device", gone(way(0, a, 1, C), 7))
    for name, raw in (("nonsense", b"GET / HTTP/1.1\r\nHost: x\r\n\r\n"), ("accepting nobody", struct.pack("<i6sxxH6sxxH", 3, a, 50, b, 61))):
        s = link(port + 1, A); s.sendall(raw); check(f"relay: {name}", gone(s))
    bad = way(0, a, 101, A); bad.sendall(struct.pack("<6sxxHI", b, 200, 1 << 30)); check("relay: a packet that is too large", gone(bad))
    check("relay: nobody listens", gone(way(2, b, 61, B, a, 51), 7))
    again = way(0, a, 100, A); check("relay: the same channel again takes its place", gone(pa)); again.sendall(packet(b, 200, b"new")); check("relay: and works", get(pb, 17) == packet(a, 100, b"new"))
    # One who does not read holds up nobody, and gets no endless queue
    slow = way(0, c, 400, C); gd = guest(b"Dan", d, C, "MHPSP001"); pd = way(0, d, 500, C); time.sleep(.2)
    t = time.time(); [pd.sendall(packet(c, 400, b"x" * 1400)) for _ in range(6000)]; again.sendall(packet(b, 200, b"now")); ok = get(pb, 17) == packet(a, 100, b"now")
    check("relay: one who does not read holds up nobody", ok and time.time() - t < 8, time.time() - t)
    many = [way(0, b, 1000 + i, B) for i in range(30)]; time.sleep(.5); shut = sum(gone(s, .05) for s in many); check("relay: only so many from one guest", 4 <= shut <= 12, shut)
    ga.close(); check("relay: who left the server is out", gone(again, 3))
    for s in opened: s.close()
    time.sleep(.5)

    # Who sees whom, by the rule of PPSSPP: the newest is first in its list, and of somebody who leaves only the address is told,
    # so the first with that address goes. Several hunters behind one address, and one whose connection broke and who comes back
    import random
    for s in (ga, gb, gc): s.close()
    time.sleep(.3)
    hall = "MHPSP005"; seen = {}; inside = {}

    def read(name):
        s = inside[name]; s.settimeout(.02)
        while True:
            try: op = s.recv(1)
            except TimeoutError: return
            except ConnectionError: return
            if not op: return
            s.settimeout(2); m = get(s, {2: 138, 3: 4, 6: 6, 7: 192}[op[0]]); s.settimeout(.02)
            if op[0] == 2:
                old = [f for f in seen[name] if f[0] == m[128:134]]
                if old: old[0][1:] = [m[134:], True]
                else: seen[name].insert(0, [m[128:134], m[134:], True])
            elif op[0] == 3:
                for f in seen[name]:
                    if f[1] == m: f[2] = False; break

    def settled():
        time.sleep(.15)
        for name in inside: read(name)
        return all(sorted(f[0] for f in seen[me] if f[2]) == sorted(o for o in inside if o != me) for me in inside)

    def enter(mac, ip): inside[mac] = guest(b"Hunter", mac, ip, hall); seen[mac] = []

    macs = [bytes([2, 0, 0, 0, 8, i]) for i in range(6)]; ips = ["127.0.0.31"] * 3 + ["127.0.0.32"] * 2 + ["127.0.0.33"]
    for i in range(6): enter(macs[i], ips[i])
    check("hall: six from three addresses see each other", settled())
    rnd = random.Random(7); fine = True
    for k in range(24):
        i = rnd.randrange(6)
        if macs[i] in inside: inside.pop(macs[i]).close()
        else: enter(macs[i], ips[i])
        fine = settled() and fine
    check("hall: nobody is lost and no ghost stays, 24 times in and out", fine)
    if macs[5] not in inside: enter(macs[5], ips[5])
    if macs[4] not in inside: enter(macs[4], ips[4])
    settled(); dead = inside.pop(macs[5]); enter(macs[5], ips[5]); ok = settled()      # the old connection is still open
    check("hall: who comes back is seen, and the dead connection ends", ok and gone(dead) and settled())
