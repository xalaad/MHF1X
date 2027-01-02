"""Read files from the game's ISO without extracting them (read-only)."""
import hashlib
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SECTOR = 2048

ISO_MD5 = "7c29d81c4fc05002527ffe7dc95b2ba0"  # ULUS-10084, v1.01
BOOT = "PSP_GAME/SYSDIR/BOOT.BIN"  # the decrypted executable; the game itself starts EBOOT.BIN
EBOOT = "PSP_GAME/SYSDIR/EBOOT.BIN"
DATABIN = "PSP_GAME/USRDIR/DATA.BIN"
SFO = "PSP_GAME/PARAM.SFO"


class Iso:
    def __init__(self, path):
        self.path = Path(path)
        self.f = open(self.path, "rb")

    def find(self, path):
        """Return (byte offset, size) of a file in the ISO 9660 image."""
        self.f.seek(16 * SECTOR)
        descriptor = self.f.read(SECTOR)
        if descriptor[1:6] != b"CD001":
            sys.exit("%s is not an ISO image (CSO files must be decompressed first)" % self.path)
        lba, size = struct.unpack_from("<I4xI", descriptor, 156 + 2)
        for part in path.split("/"):
            self.f.seek(lba * SECTOR)
            data, o = self.f.read(size), 0
            while o < len(data):
                n = data[o]
                if n == 0:  # entries don't cross sectors
                    o = (o // SECTOR + 1) * SECTOR
                    continue
                if data[o + 33:o + 33 + data[o + 32]].split(b";")[0].decode("latin-1") == part:
                    lba, size = struct.unpack_from("<I4xI", data, o + 2)
                    break
                o += n
            else:
                sys.exit("%s not found in %s" % (path, self.path))
        return lba * SECTOR, size

    def read(self, path):
        offset, size = self.find(path)
        self.f.seek(offset)
        return self.f.read(size)

    def databin(self):
        return DataBin(self.f, *self.find(DATABIN))

    def md5(self):
        self.f.seek(0)
        return hashlib.file_digest(self.f, "md5").hexdigest()


class DataBin:
    """DATA.BIN's index, in little-endian u32: the start sectors, going up. The first is also the size of
    the index, the last the size of the file. Then pairs of entry and exact size in bytes, ended by a zero.
    """

    def __init__(self, f, offset, size):
        self.f, self.offset, self.size = f, offset, size
        self.index_sectors = struct.unpack("<I", self._at(0, 4))[0]
        if not 0 < self.index_sectors <= 1024:
            raise ValueError("implausible index size: %d sectors" % self.index_sectors)
        raw = self._at(0, self.index_sectors * SECTOR)
        words = struct.unpack("<%dI" % (len(raw) // 4), raw)
        n = next((i for i in range(1, len(words)) if words[i] <= words[i - 1]), len(words))
        self.starts = words[:n]
        self.count = n - 1
        self.sizes = {}
        self.sizes_offset = n * 4
        for i in range(n, len(words) - 1, 2):
            if words[i] == 0:
                break
            self.sizes[words[i]] = words[i + 1]
        if self.starts[-1] * SECTOR != self.size:
            raise ValueError("end sentinel does not match the file size")

    def _at(self, offset, size):
        self.f.seek(self.offset + offset)
        return self.f.read(size)

    def sectors(self, i):
        return self.starts[i + 1] - self.starts[i]

    def iso_offset(self, i):
        return self.offset + self.starts[i] * SECTOR

    def read(self, i, limit=None):
        size = self.sizes.get(i, self.sectors(i) * SECTOR)
        return self._at(self.starts[i] * SECTOR, size if limit is None else min(size, limit))


def open_iso(path=None):
    """Open the given ISO, or the only one in the project folder."""
    if path is None:
        found = sorted(ROOT.glob("*.iso"))
        if len(found) != 1:
            sys.exit("Give the path of your game ISO (%d found in %s)" % (len(found), ROOT))
        path = found[0]
    if not Path(path).is_file():
        sys.exit("No such file: %s" % path)
    return Iso(path)
