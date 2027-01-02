import list from "../../public/patch/options.json" with { type: "json" };

// The settings of the mod on the disc, see scripts/options.py: a mark, a byte per setting, and a stamp

export interface Setting { id: number; name: string; help: string; options: string[]; value: number }
export const GROUPS: { name: string; about: string; settings: Setting[] }[] = list.groups;
/** Every setting as the mod comes, by its number. */
export const DEFAULTS: readonly number[] = list.values;

const SIGN = "SETSMH1X";
const ROOM = 60;
/** Where the block is in the finished game. */
export const PLACE = list.at;

/** The block for these choices. Its stamp tells the game that they are newer than the settings it has kept. 0 for the defaults. */
export function block(values: readonly number[]): Uint8Array<ArrayBuffer> {
  const data = new Uint8Array(SIGN.length + ROOM + 4);
  data.set(new TextEncoder().encode(SIGN));
  data.set(values, SIGN.length);
  if (values.some((value, id) => value !== DEFAULTS[id])) {
    let stamp = 0x811c9dc5;
    for (const value of values) stamp = Math.imul(stamp ^ value, 0x01000193) >>> 0;
    new DataView(data.buffer).setUint32(SIGN.length + ROOM, (stamp | 1) >>> 0, true);
  }
  return data;
}

/** What somebody has chosen when they patched this game, from its program. null = nothing. */
export function chosen(program: string): number[] | null {
  const at = program.indexOf(SIGN);
  if (at < 0) return null;
  const data = program.slice(at + SIGN.length, at + SIGN.length + ROOM + 4);
  if (data.slice(ROOM) === "\0\0\0\0") return null;
  const values = [...DEFAULTS];
  for (const { settings } of GROUPS) for (const { id, options } of settings) {
    const value = data.charCodeAt(id);
    if (value < options.length) values[id] = value;
  }
  return values;
}
