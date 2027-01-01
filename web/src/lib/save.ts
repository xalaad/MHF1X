// Reads a hunter out of the game's save file. The places of everything are in docs/SPEC.md, section 4.
import { openSave } from "./psp-save.ts";
import type { Chef } from "./kitchen.ts";
import type { Gender } from "./types";

const PLAIN = 0x30000;
const FIRST = 0x1000;
const SIZE = 0x5000;
const NAME = 0x1c;
const NAME_MOST = 10;
const [GEAR, ITEMS, POUCH, QUESTS] = [0x78, 0x780, 0xc58, 0xc30];
const [MORE, MARK] = [0x46a0, 0x3158424d]; // the places that the mod adds
const [PLACES, MORE_PLACES, POUCH_PLACES] = [300, 200, 20];
const [CATS, CATS_MOST, AT_WORK] = [0xe30, 5, 3];
const MELEE = 5;
const BOWGUN = 6;
/** The site's numbers for armor, by the game's kind: legs, head, chest, arms, waist. */
const ARMOR = [5000, 1000, 2000, 3000, 4000];
const [WISHES, WISH_FILE, UPGRADE] = [10, "MH1W", 0x80];

/** The quests in the order of the bits that say which are done. */
const ORDER = ([[1, 11], [101, 109], [201, 209], [1001, 1020], [1101, 1121], [2001, 2015], [2101, 2113], [2201, 2217], [3001, 3007], [4001, 4005],
  [10001, 10009], [10101, 10109], [10201, 10212], [10301, 10311], [10401, 10410], [10501, 10510], [20001, 20050], [1021, 1022], [2016, 2017], [3008, 3010]] as const)
  .flatMap(([from, to]) => Array.from({ length: to - from + 1 }, (_, i) => from + i));
/** The urgent quests that raise the hunter's rank. */
const RANKS = [[2216, 5], [2109, 4], [3002, 3], [1119, 2]] as const;
const POINTS = [10, 400, 800, 1600, 2800, 4400, 6400, 8800, 11600, 14800, 18400, 22400, 26800, 31800, 37400, 43600, 50400, 57900, 66100, 75000, 84600, 95000,
  106200, 118200, 131200, 145200, 160200, 177200, 197200, 222200, 1000000];

export interface Hunter {
  name: string;
  gender: Gender;
  rank: number;
  points: number;
  /** The points where the game's bar starts and ends. */
  bar: [number, number];
  money: number;
  seconds: number;
  weapon: number | null;
  armor: number[];
  /** All they own, by the site's numbers. */
  weapons: number[];
  pieces: number[];
  items: Record<number, number>;
  done: number[];
  /** The Felyne chefs at work. */
  cats: Chef[];
}

export interface Wish {
  kind: "weapon" | "armor";
  id: number;
  upgrade: boolean;
}

const gearOf = (kind: number, id: number): Omit<Wish, "upgrade"> | null =>
  !id ? null : kind === MELEE ? { kind: "weapon", id } : kind === BOWGUN ? { kind: "weapon", id: 1000 + id } : kind in ARMOR ? { kind: "armor", id: ARMOR[kind] + id } : null;

function hunterAt(data: DataView): Hunter | null {
  const letters = Array.from({ length: NAME_MOST }, (_, i) => data.getUint16(NAME + 2 * i, true));
  const name = String.fromCharCode(...letters.slice(0, letters.includes(0) ? letters.indexOf(0) : NAME_MOST));
  if (data.getUint8(0) !== 1 || !name) return null;

  const more = data.getUint32(MORE, true) === ((data.getUint32(NAME, true) ^ MARK) >>> 0);
  const rows = (at: number, size: number, count: number) => Array.from({ length: count }, (_, i) => at + size * i);
  const gear = [...rows(GEAR, 6, PLACES), ...(more ? rows(MORE + 4, 6, MORE_PLACES) : [])].flatMap((at) => (data.getUint8(at) ? gearOf(data.getUint8(at + 1), data.getUint16(at + 2, true)) ?? [] : []));
  const items: Record<number, number> = {};
  for (const at of [...rows(ITEMS, 4, PLACES), ...rows(POUCH, 4, POUCH_PLACES), ...(more ? rows(MORE + 4 + 6 * MORE_PLACES, 4, MORE_PLACES) : [])]) {
    const [item, count] = [data.getUint16(at, true), data.getInt16(at + 2, true)];
    if (item && count > 0) items[item] = (items[item] ?? 0) + count;
  }
  const done = ORDER.filter((_, bit) => (data.getUint8(QUESTS + (bit >> 3)) >> (bit & 7)) & 1);
  const points = data.getUint32(0x30, true);
  const next = POINTS.findIndex((n) => points < n);
  return {
    name, gender: data.getUint8(1) ? "female" : "male", points, done, items,
    rank: RANKS.find(([quest]) => done.includes(quest))?.[1] ?? 1,
    bar: next < 0 ? [0, points] : [POINTS[next - 1] ?? 0, POINTS[next]],
    money: data.getUint32(0x34, true), seconds: data.getUint32(0xc50, true),
    weapon: gearOf(data.getUint8(0xd), data.getUint16(0xe, true))?.id ?? null,
    armor: ARMOR.flatMap((_, kind) => gearOf(kind, data.getUint16(0x12 + 2 * kind, true))?.id ?? []),
    cats: rows(CATS, 16, CATS_MOST).filter((at) => data.getUint8(at) === AT_WORK).map((at) => ({ level: data.getUint8(at + 3), taste: data.getUint8(at + 6), set: data.getUint8(at + 7) })),
    weapons: gear.filter((g) => g.kind === "weapon").map((g) => g.id), pieces: gear.filter((g) => g.kind === "armor").map((g) => g.id),
  };
}

/** All hunters in a file MHPSP.BIN, as the PSP or PPSSPP writes it. None if it is something else. */
export function readHunters(file: Uint8Array): Hunter[] {
  if (file.length !== PLAIN && file.length !== PLAIN + 16) return [];
  const data = file.length === PLAIN ? file : openSave(file);
  const hunters: Hunter[] = [];
  for (let at = FIRST; at + SIZE <= data.length; at += SIZE) {
    const hunter = hunterAt(new DataView(data.buffer, data.byteOffset + at, SIZE));
    if (hunter) hunters.push(hunter);
  }
  return hunters;
}

/** The mod's wishlist, MHF1XWSH.BIN. Nothing if it is another file. */
export function readWishes(file: Uint8Array): Wish[] | null {
  if (file.length !== 4 + 4 * WISHES || String.fromCharCode(...file.subarray(0, 4)) !== WISH_FILE) return null;
  const data = new DataView(file.buffer, file.byteOffset);
  return Array.from({ length: WISHES }, (_, i) => [data.getUint16(4 + 4 * i, true), data.getUint16(6 + 4 * i, true)]).flatMap(([id, kind]) => {
    const gear = gearOf(kind & ~UPGRADE, id);
    return gear ? [{ ...gear, upgrade: Boolean(kind & UPGRADE) }] : [];
  });
}
