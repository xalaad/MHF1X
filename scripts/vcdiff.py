"""Write a VCDIFF (RFC 3284) patch, the format of xdelta3.

The pieces are given by the caller instead of being searched for, so the patch holds
exactly the bytes passed as Add and nothing else from the game.
"""
import collections
import struct
import zlib

Copy = collections.namedtuple("Copy", "offset size")  # from the original file
Add = collections.namedtuple("Add", "data")
Zeros = collections.namedtuple("Zeros", "size")

WINDOW = 4 << 20  # target bytes per window
RUN, ADD, COPY = 0, 1, 19  # opcodes of the default table whose size follows


def varint(n):
    out = [n & 0x7F]
    while n > 0x7F:
        n >>= 7
        out.append(n & 0x7F | 0x80)
    return bytes(reversed(out))


def size_of(piece):
    return len(piece.data) if isinstance(piece, Add) else piece.size


def split(piece, n):
    if isinstance(piece, Add):
        return Add(piece.data[:n]), Add(piece.data[n:])
    if isinstance(piece, Zeros):
        return Zeros(n), Zeros(piece.size - n)
    return Copy(piece.offset, n), Copy(piece.offset + n, piece.size - n)


def windows(pieces):
    window, room = [], WINDOW
    for piece in pieces:
        while size_of(piece):
            now, piece = split(piece, min(room, size_of(piece)))
            window.append(now)
            room -= size_of(now)
            if not room:
                yield window
                window, room = [], WINDOW
    if window:
        yield window


def encode_window(source, window):
    copies = [p for p in window if isinstance(p, Copy)]
    start = min((p.offset for p in copies), default=0)
    segment = max((p.offset + p.size for p in copies), default=0) - start
    data, code, addresses, check, total = b"", b"", b"", 1, 0
    for p in window:
        n = size_of(p)
        if isinstance(p, Copy):
            code += bytes([COPY]) + varint(n)
            addresses += varint(p.offset - start)
            source.seek(p.offset)
            made = source.read(n)
        elif isinstance(p, Zeros):
            code += bytes([RUN]) + varint(n)
            data += b"\0"
            made = bytes(n)
        else:
            code += bytes([ADD]) + varint(n)
            data += p.data
            made = p.data
        check = zlib.adler32(made, check)
        total += n
    body = (varint(total) + b"\0" + varint(len(data)) + varint(len(code)) + varint(len(addresses))
            + struct.pack(">I", check) + data + code + addresses)
    head = b"\x05" + varint(segment) + varint(start) if copies else b"\x04"
    return head + varint(len(body)) + body


def write(path, source, pieces):
    with open(path, "wb") as f:
        f.write(b"\xD6\xC3\xC4\0\0")
        for window in windows(pieces):
            f.write(encode_window(source, window))
