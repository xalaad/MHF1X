import words from "#locale/patcher.json" with { type: "json" };
import { chosen } from "./options.ts";
import { fillIn } from "./text.ts";

const texts = words.isoCheck;
// Applies the xdelta (VCDIFF, RFC 3284) patch to an ISO inside the browser.
// Works on Blobs and copies nothing big: the result is made of slices of the
// original file plus the mod's own bytes. Supports what scripts/vcdiff.py writes.

const SECTOR = 2048;
const BOOT_FILE = ["PSP_GAME", "SYSDIR", "EBOOT.BIN"];
const ISO_SIZE = 741277696;
const GAME_ID = "ULUS-10084";
const OTHER_VERSIONS: Record<string, string> = {
  "ULES-00318": texts.theEuropeanVersion,
  "ULJM-05066": texts.theJapaneseVersionMonsterHunter,
};

/** Its message tells the visitor what is wrong and what to do. */
export class PatchError extends Error {}

type Bytes = Uint8Array<ArrayBuffer>;
interface Place {
  offset: number;
  size: number;
}

const bytes = async (blob: Blob, offset: number, size: number): Promise<Bytes> =>
  new Uint8Array(await blob.slice(offset, offset + size).arrayBuffer());

const text = (data: Uint8Array) => new TextDecoder("latin1").decode(data);

/** The place of a file in the ISO 9660 image, or null. */
async function findFile(iso: Blob, path: string[]): Promise<Place | null> {
  const placeAt = (data: Uint8Array, at: number): Place => {
    const view = new DataView(data.buffer, data.byteOffset + at);
    return { offset: view.getUint32(2, true) * SECTOR, size: view.getUint32(10, true) };
  };
  let place = placeAt(await bytes(iso, 16 * SECTOR, SECTOR), 156);
  for (const part of path) {
    const folder = await bytes(iso, place.offset, Math.min(place.size, 1 << 20));
    let found: Place | null = null;
    for (let at = 0; at + 33 < folder.length && !found; ) {
      if (!folder[at]) {
        at = (Math.floor(at / SECTOR) + 1) * SECTOR; // entries don't cross sectors
        continue;
      }
      const name = text(folder.subarray(at + 33, at + 33 + folder[at + 32])).split(";")[0];
      if (name === part) found = placeAt(folder, at);
      at += folder[at];
    }
    if (!found) return null;
    place = found;
  }
  return place;
}

/** The mod in a game that was patched before, and the settings chosen then. Both null for the original. */
export interface Found {
  mod: string | null;
  settings: number[] | null;
}

/** Throws a PatchError that says what is wrong if this isn't a game we can patch: the original, or one with any version of the mod. */
export async function identify(iso: Blob): Promise<Found> {
  const magic = text(await bytes(iso, 0, 4));
  if (magic === "CISO" || magic === "ZISO") {
    throw new PatchError(texts.thisIsACompressedCopy);
  }
  if (magic === "MCom") {
    throw new PatchError(texts.thisIsACompressedCopy2);
  }
  if (/^(PK|7z|Rar)/.test(magic)) {
    throw new PatchError(texts.thisIsAnArchiveExtract);
  }
  if (text(await bytes(iso, 16 * SECTOR + 1, 5)) !== "CD001") throw new PatchError(texts.thisFileIsNotA);

  const disc = await findFile(iso, ["UMD_DATA.BIN"]);
  const id = disc ? text(await bytes(iso, disc.offset, 10)) : "";
  if (id in OTHER_VERSIONS) {
    throw new PatchError(fillIn(texts.thisIsOtherVersionsId, { other_versions: OTHER_VERSIONS[id], id, game_id: GAME_ID }));
  }
  if (id !== GAME_ID) {
    throw new PatchError(fillIn(texts.thisIsADifferentGame, { more: id ? ` (${id})` : "", game_id: GAME_ID }));
  }

  const boot = await findFile(iso, BOOT_FILE);
  const program = boot ? await bytes(iso, boot.offset, boot.size) : new Uint8Array();
  // The original's is encrypted, so a plain one was put there by somebody
  const plain = text(program.subarray(1, 4)) === "ELF" ? text(program) : null;
  const mod = plain?.match(/MHF1X (\d+(?:\.\d+)+)/)?.[1] ?? null;
  if (plain && !mod) throw new PatchError(texts.thisIsoHasAlreadyBeen);
  if (iso.size !== ISO_SIZE) throw new PatchError(texts.thisIsTheRightGame);
  return { mod, settings: plain ? chosen(plain) : null };
}

function adler32(data: Uint8Array, check: number) {
  let a = check & 0xffff;
  let b = check >>> 16;
  for (let i = 0; i < data.length; ) {
    const end = Math.min(i + 3800, data.length); // more would overflow
    for (; i < end; i++) {
      a += data[i];
      b += a;
    }
    a %= 65521;
    b %= 65521;
  }
  return ((b << 16) | a) >>> 0;
}

/** Reads the numbers of a VCDIFF file: 7 bits in a byte, the highest first. */
class Reader {
  data: Bytes;
  at: number;

  constructor(data: Bytes, at: number) {
    this.data = data;
    this.at = at;
  }

  byte() {
    return this.data[this.at++];
  }

  number() {
    let value = 0;
    let next: number;
    do {
      next = this.byte();
      value = value * 128 + (next & 127);
    } while (next & 128);
    return value;
  }
}

const RUN = 0;
const ADD = 1;
const COPY = 19;

/**
 * Returns the patched ISO, or hands it to write piece by piece and returns null. Every part of it is checked
 * against the checksums in the patch, so a damaged or modified game is always noticed. The patch fits the original and every game
 * with the mod. change: other bytes for one place of the result, with the same 8 in front as are there.
 */
export async function applyPatch(
  iso: Blob, patch: Bytes, progress: (share: number) => void = () => {}, write?: (piece: Bytes) => Promise<void>,
  change?: { at: number; data: Uint8Array },
): Promise<Blob | null> {
  const damaged = () => new PatchError(texts.thePatchDidNotArrive);
  if (patch[0] !== 0xd6 || patch[1] !== 0xc3 || patch[2] !== 0xc4 || patch[3] || patch[4]) throw damaged();

  const parts: BlobPart[] = [];
  let written = Promise.resolve(); // the last piece is still on its way to the disk while the next is read
  const window = new Reader(patch, 5);
  let done = 0;
  while (window.at < patch.length) {
    const flags = window.byte();
    if (flags !== 4 && flags !== 5) throw damaged();
    const segment = flags & 1 ? window.number() : 0;
    const start = flags & 1 ? window.number() : 0;
    window.number(); // the length of the rest
    const total = window.number();
    if (window.byte()) throw damaged();
    const [dataSize, codeSize, addressSize] = [window.number(), window.number(), window.number()];
    const expected = new DataView(patch.buffer, patch.byteOffset + window.at).getUint32(0);

    let data = window.at + 4;
    const code = new Reader(patch, data + dataSize);
    const codeEnd = code.at + codeSize;
    const address = new Reader(patch, codeEnd);
    let check = 1;
    let made = 0;
    while (code.at < codeEnd) {
      const instruction = code.byte();
      const size = code.number();
      let piece: Bytes;
      let slice: Blob | null = null; // of the game itself: nothing to keep in memory
      if (instruction === COPY) {
        const offset = address.number();
        if (offset + size > segment) throw damaged();
        slice = iso.slice(start + offset, start + offset + size);
        piece = new Uint8Array(await slice.arrayBuffer());
      } else if (instruction === ADD) {
        piece = patch.slice(data, (data += size));
      } else if (instruction === RUN) {
        piece = new Uint8Array(size).fill(patch[data++]);
      } else {
        throw damaged();
      }
      check = adler32(piece, check);
      const place = change ? change.at - done - made : 0;
      if (change && place < piece.length && place + change.data.length > 0) {
        for (let i = Math.max(0, -place); i < change.data.length && place + i < piece.length; i++) {
          if (i < 8 && piece[place + i] !== change.data[i]) throw damaged();
          piece[place + i] = change.data[i];
        }
        slice = null;
      }
      if (!write) parts.push(slice ?? piece);
      if (write) {
        await written;
        written = write(piece);
      }
      made += piece.length;
    }
    if (made !== total || check !== expected) {
      throw new PatchError(texts.thisIsTheRightGame2);
    }
    done += total;
    window.at = codeEnd + addressSize;
    progress(done / iso.size);
  }
  await written;
  return write ? null : new Blob(parts, { type: "application/octet-stream" });
}
