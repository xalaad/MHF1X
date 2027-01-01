/**
 * Takes a save from one region of the game to another. All three keep their hunters in the same places; what differs is the
 * folder, the key that locks the file, and with it the sums in PARAM.SFO by which a PSP knows that nobody touched the save.
 */
import { openSave } from "./psp-save.ts";

const hex = (text: string) => Uint8Array.from(text.match(/../g)!, (pair) => parseInt(pair, 16));
const [WEST, EAST] = [hex("9f486cc283a1b4ebd0b23c3fe97044df"), hex("3e0db2ef5ea5beefd6ad8e0f6eadfe9f")];
/** Europe has the key of Japan. */
export const REGIONS = { usa: { folder: "ULUS10084", key: WEST }, europe: { folder: "ULES00318", key: EAST }, japan: { folder: "ULJM05066", key: EAST } };
export type Region = keyof typeof REGIONS;
export const SAVE_FILE = "MHPSP.BIN", ABOUT_FILE = "PARAM.SFO";

const BLOCK = 16;
const [PLAIN, LOCKED] = [0x30000, 0x30010];
const [ALL_KEY, SUM_KEY] = [hex("9802c4e6ec9e9e2ffc634ce42fbb4668"), hex("8485c848750843bc9b9aeca79c7f6018")];
const SUM_MARK = hex("faaa50ec2fde5493ad14b2cea53005df");
const NEWER = 0x21;                                           // how the sums are made, at the start of SAVEDATA_PARAMS
const [FIRST, LAST, SUMS] = [0x10, 0x70, 128];               // where two of them are; a third, at 0x20, only the PSP that saved can make
const [ENTRY, ENTRY_NAME] = [32, 13];                        // in SAVEDATA_FILE_LIST

const mix = (a: Uint8Array, b: Uint8Array) => a.map((n, i) => n ^ b[i]);

async function aes(key: Uint8Array, data: Uint8Array) {
  const made = await crypto.subtle.importKey("raw", new Uint8Array(key), "AES-CBC", false, ["encrypt"]);
  return new Uint8Array(await crypto.subtle.encrypt({ name: "AES-CBC", iv: new Uint8Array(BLOCK) }, made, new Uint8Array(data)));
}

/** AES-CMAC of whole blocks. */
async function sum(key: Uint8Array, data: Uint8Array) {
  const zero = (await aes(key, new Uint8Array(BLOCK))).subarray(0, BLOCK);
  const twice = zero.map((n, i) => (n << 1) | ((zero[i + 1] ?? 0) >> 7));
  if (zero[0] & 0x80) twice[BLOCK - 1] ^= 0x87;
  const all = new Uint8Array(Math.ceil(data.length / BLOCK) * BLOCK);
  all.set(data);
  for (let i = 0; i < BLOCK; i++) all[all.length - BLOCK + i] ^= twice[i];
  return (await aes(key, all)).slice(all.length - BLOCK, all.length);
}

/** The places of the entries of a PARAM.SFO. */
function entries(file: Uint8Array) {
  const data = new DataView(file.buffer, file.byteOffset, file.length);
  if (file.length < 20 || data.getUint32(0, false) !== 0x00505346) return null;
  const [names, values, count] = [data.getUint32(8, true), data.getUint32(12, true), data.getUint32(16, true)];
  const places = new Map<string, { at: number; size: number; length: number }>();
  for (let i = 0; i < count; i++) {
    const at = 20 + 16 * i, name = names + data.getUint16(at, true);
    const place = { at: values + data.getUint32(at + 12, true), size: data.getUint32(at + 8, true), length: at + 4 };
    if (place.at + place.size > file.length) return null;
    places.set(text(file, name, 64), place);
  }
  return places;
}

function text(file: Uint8Array, at: number, most: number) {
  const end = file.subarray(at, at + most).indexOf(0);
  return String.fromCharCode(...file.subarray(at, at + (end < 0 ? most : end)));
}

/** Which region a save is from, by its PARAM.SFO. */
export function regionOf(about: Uint8Array): Region | null {
  const place = entries(about)?.get("SAVEDATA_DIRECTORY");
  if (!place) return null;
  const folder = text(about, place.at, place.size);
  return (Object.keys(REGIONS) as Region[]).find((region) => folder.startsWith(REGIONS[region].folder)) ?? null;
}

/** Only the first block depends on the key of the game: the rest stays as it is. */
export function relock(save: Uint8Array, from: Region, to: Region): Uint8Array {
  let file = save.slice();
  if (save.length === PLAIN) {                                 // PPSSPP can save without a lock
    const locked = new Uint8Array(LOCKED);
    crypto.getRandomValues(locked.subarray(0, BLOCK));
    locked.set(save, BLOCK);
    locked.set(openSave(locked), BLOCK);
    file = locked;
    from = "usa";                                             // the key of openSave
  }
  if (file.length !== LOCKED) throw new Error("not a save of this game");
  file.set(mix(mix(file.subarray(0, BLOCK), REGIONS[from].key), REGIONS[to].key));
  return file;
}

export async function convert(save: Uint8Array, about: Uint8Array, to: Region): Promise<{ save: Uint8Array; about: Uint8Array }> {
  const from = regionOf(about), places = entries(about);
  const [folder, files, sums] = ["SAVEDATA_DIRECTORY", "SAVEDATA_FILE_LIST", "SAVEDATA_PARAMS"].map((name) => places?.get(name));
  if (!from || !folder || !files || !sums || sums.size < SUMS) throw new Error("not a PARAM.SFO of this game");
  const locked = relock(save, from, to), made = about.slice();
  const put = (place: number, bytes: Uint8Array) => made.set(bytes, place);
  const name = (word: string) => new TextEncoder().encode(word);

  made.fill(0, folder.at, folder.at + folder.size);
  put(folder.at, name(REGIONS[to].folder));
  new DataView(made.buffer).setUint32(folder.length, REGIONS[to].folder.length + 1, true);

  const rows = Array.from({ length: Math.floor(files.size / ENTRY) }, (_, i) => files.at + ENTRY * i);
  const row = rows.find((at) => text(made, at, ENTRY_NAME) === SAVE_FILE) ?? rows.find((at) => !made[at])!;
  const seal = mix(mix(await sum(SUM_KEY, locked), SUM_MARK), REGIONS[to].key);
  put(row, name(SAVE_FILE));
  put(row + ENTRY_NAME, (await aes(SUM_KEY, seal)).subarray(0, BLOCK));

  made.fill(0, sums.at + 1, sums.at + 0x20);
  made.fill(0, sums.at + 0x30, sums.at + SUMS);
  made[sums.at] = NEWER;
  put(sums.at + LAST, mix(await sum(SUM_KEY, made), SUM_MARK));
  put(sums.at + FIRST, await sum(ALL_KEY, made));
  return { save: locked, about: made };
}

const CRC = Uint32Array.from({ length: 256 }, (_, n) => { for (let i = 0; i < 8; i++) n = n & 1 ? (n >>> 1) ^ 0xedb88320 : n >>> 1; return n >>> 0; });

/** A ZIP of a few files, stored as they are. */
export function zip(files: { name: string; data: Uint8Array }[]): Uint8Array {
  const parts: Uint8Array[] = [], list: Uint8Array[] = [];
  let at = 0;
  for (const { name, data } of files) {
    const word = new TextEncoder().encode(name);
    let crc = 0xffffffff;
    for (const n of data) crc = (crc >>> 8) ^ CRC[(crc ^ n) & 0xff];
    const head = new Uint8Array(46 + word.length), view = new DataView(head.buffer);
    view.setUint32(0, 0x02014b50, true);
    view.setUint16(4, 20, true); view.setUint16(6, 20, true); view.setUint16(14, 0x21, true); // January 1, 1980
    view.setUint32(16, ~crc >>> 0, true); view.setUint32(20, data.length, true); view.setUint32(24, data.length, true);
    view.setUint16(28, word.length, true); view.setUint32(42, at, true);
    head.set(word, 46);
    const local = new Uint8Array(30 + word.length);
    new DataView(local.buffer).setUint32(0, 0x04034b50, true);
    local.set(head.subarray(6, 30), 4);
    local.set([0, 0], 28);
    local.set(word, 30);
    parts.push(local, data); list.push(head);
    at += local.length + data.length;
  }
  const end = new Uint8Array(22), view = new DataView(end.buffer);
  view.setUint32(0, 0x06054b50, true);
  view.setUint16(8, files.length, true); view.setUint16(10, files.length, true);
  view.setUint32(12, list.reduce((n, head) => n + head.length, 0), true); view.setUint32(16, at, true);
  const all = [...parts, ...list, end], out = new Uint8Array(all.reduce((n, part) => n + part.length, 0));
  all.reduce((place, part) => { out.set(part, place); return place + part.length; }, 0);
  return out;
}
