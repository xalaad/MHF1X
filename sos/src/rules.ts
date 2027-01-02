/** What a call for help may say. The contract for all apps is in README.md. */

/** Public servers only, the ones of web/src/lib/servers.ts: a call must not lead players to any other computer. */
export const SERVERS = ["socom.cc", "psp.mgn.pub", "eahub.eu", "psi-hate.com", "jpa36a7.glddns.com", "sayaakanlawan.my.id", "adhoc.gamesnexus.ovh"];

/** The quests of the Gathering Hall, with treasure hunts and events: first and last number of each run. */
const F1_QUESTS = [[1, 11], [101, 109], [201, 209], [1001, 1022], [1101, 1121], [2001, 2017], [2101, 2113], [2201, 2217], [3001, 3010], [4001, 4005], [60001, 60019]];

/** Each game by the key that MHX uses. Freedom 2 (F2), Unite (FU) and Portable 3rd (P3) come later: a line here each. */
const GAMES: Record<string, { hall: RegExp; secret: RegExp; quest: (id: number) => boolean }> = {
  // The four open worlds and their ten halls. Private worlds are Z and a code: only who sends that code hears of their quests.
  F1: { hall: /^(MHPSP0|MHF1X[234])0\d$/, secret: /^Z[A-Z0-9]{5}0\d$/, quest: (id) => F1_QUESTS.some(([from, to]) => id >= from && id <= to) },
};
const RANKS = ["low", "high", "g"];

export interface Call {
  id: string;
  game: string;
  server: string;
  /** The hall's group on the server, for example MHPSP003 */
  hall: string;
  /** The quest's number, or null for any */
  quest: number | null;
  rank: string | null;
  /** "hall": waiting before the quest. "quest": the hunters are in it already */
  stage: string;
  /** Free places, 1 to 3 */
  free: number;
  /** The game itself counts the free places. Otherwise the caller entered them */
  counted: boolean;
  name: string;
  /** The caller's version of the mod, or null without it */
  mod: string | null;
  /** How many said that they are on their way */
  coming: number;
  /** Milliseconds since 1970 */
  since: number;
}
export type Wish = Omit<Call, "id" | "coming" | "since">;

export class Refused extends Error {
  constructor(readonly status: number, readonly code: string, text: string) { super(text); }
}
const wrong = (field: string, text: string) => new Refused(400, `wrong-${field}`, text);

export const isGame = (game: unknown): game is string => typeof game === "string" && Object.hasOwn(GAMES, game);

export function freePlaces(free: unknown): number {
  if (free !== 1 && free !== 2 && free !== 3) throw wrong("free", "Free places are 1, 2 or 3.");
  return free;
}

export function stageOf(stage: unknown): string {
  if (stage !== "hall" && stage !== "quest") throw wrong("stage", "The stage is hall or quest.");
  return stage;
}

export function serverOf(server: unknown): string {
  const host = typeof server === "string" ? server.toLowerCase() : "";
  if (!SERVERS.includes(host)) throw wrong("server", "Only the public servers can be reached by everybody.");
  return host;
}
function hallOf(game: string, hall: unknown): string {
  if (typeof hall !== "string" || !GAMES[game].hall.test(hall)) throw wrong("hall", "Only halls of the open worlds are shown.");
  return hall;
}

/** Of a reported quest: also the halls of private worlds. */
const anyHallOf = (game: string, hall: unknown): string => (typeof hall === "string" && GAMES[game].secret.test(hall) ? hall : hallOf(game, hall));
/** The world of a hall: its name without the hall's own two digits. */
const worldOf = (hall: string) => hall.slice(0, -2);
/** The private world that a game asks for, or null. */
export function secretWorld(game: string, world: string | null): string | null {
  if (world === null) return null;
  if (!GAMES[game].secret.test(`${world}00`)) throw wrong("world", "A private world is Z and five letters or digits.");
  return world;
}

/** A quest that hunters have posted or are in, with or without a call for help. Its first hunter's game reports it. */
export interface Hunt {
  id: string;
  game: string;
  server: string;
  hall: string;
  /** Tells the quests of a hall apart: four signs that the games in that hall make from the group */
  mark: string;
  quest: number;
  /** Hunters in it now, and how many it takes */
  hunters: number;
  size: number;
  /** Those whose names are known, the host first */
  names: string[];
  stage: string;
  /** When its time is over, in milliseconds since 1970. null before the hunters leave */
  ends: number | null;
  /** It takes a password. Only the boards in the game show it */
  locked: boolean;
  since: number;
}
/** The private world it belongs to, or null. */
export const secretOf = ({ game, hall }: Pick<Hunt, "game" | "hall">) => (GAMES[game].secret.test(hall) ? worldOf(hall) : null);
/** Not for the website, the apps or listeners. */
export const isHidden = (hunt: Hunt) => hunt.locked || secretOf(hunt) !== null;
export type Report = Omit<Hunt, "id" | "since">;

const markOf = (mark: unknown): string => {
  if (!(typeof mark === "string" && /^[0-9a-f]{4}$/.test(mark))) throw wrong("mark", "The mark is four signs, 0 to 9 and a to f.");
  return mark;
};
const LONGEST_QUEST = 60; // minutes
const oneToFour = (n: unknown): n is number => typeof n === "number" && Number.isInteger(n) && n >= 1 && n <= 4;
const questOf = (game: string, quest: unknown): number => {
  if (!(typeof quest === "number" && Number.isInteger(quest) && GAMES[game].quest(quest))) throw wrong("quest", "This quest is not known.");
  return quest;
};

/** Where a quest is, and what it says. null: it is over. */
export function readHunt(body: Record<string, unknown>, now: number): { place: Pick<Hunt, "game" | "server" | "hall" | "mark">; by: string; news: { hunt: Report; keep: number | null } | null } {
  const { game, server, hall, mark, by, quest, hunters, size, left, names = [], keep = null, locked = false } = body;
  if (!isGame(game)) throw wrong("game", "This game has no SOS yet.");
  const place = { game, server: serverOf(server), hall: anyHallOf(game, hall), mark: markOf(mark) }, from = markOf(by);
  if (body.stage === "over") return { place, by: from, news: null };
  const stage = stageOf(body.stage);
  if (!oneToFour(size) || !oneToFour(hunters) || hunters > size) throw wrong("hunters", "Hunters and places are 1 to 4.");
  if (stage === "quest" && !(typeof left === "number" && Number.isInteger(left) && left >= 0 && left <= LONGEST_QUEST * 60)) throw wrong("left", "How many seconds are left, an hour at most.");
  if (typeof locked !== "boolean") throw wrong("locked", "Locked is true or false.");
  if (!Array.isArray(names)) throw wrong("names", "The names are a list.");
  if (keep !== null && !(typeof keep === "number" && Number.isInteger(keep) && keep >= 2)) throw wrong("keep", "How many seconds it stays without another report, 2 at least.");
  return { place, by: from, news: { keep, hunt: { ...place, quest: questOf(game, quest), hunters, size, names: names.slice(0, hunters).map(nameOf), stage, locked, ends: stage === "quest" ? now + (left as number) * 1000 : null } } };
}

// Letters, digits, spaces, - and _ of any language: no links, no invisible signs
const nameOf = (name: unknown): string => (typeof name === "string" ? [...name.slice(0, 200).normalize("NFC").replace(/[^\p{L}\p{M}\p{N} _-]/gu, "").replace(/\p{M}{3,}/gu, "").replace(/\s+/g, " ").trim()].slice(0, 16).join("").trim() : "") || "Hunter";
const modOf = (mod: unknown): string | null => {
  if (mod === null) return null;
  if (!(typeof mod === "string" && /^\d{1,3}\.\d{1,3}\.\d{1,3}$/.test(mod))) throw wrong("mod", "The version looks like 1.24.0.");
  return mod;
};

/** A hunter of a reported quest asks for help from inside the game. The quest itself says how many places are free. */
export type Flare = Pick<Call, "name" | "mod">;
export function readFlare(body: Record<string, unknown>): { place: Pick<Hunt, "game" | "server" | "hall" | "mark">; by: string | null; flare: Flare | null } {
  const { game, server, hall, mark, by, on, name, mod = null } = body;
  if (!isGame(game)) throw wrong("game", "This game has no SOS yet.");
  const place = { game, server: serverOf(server), hall: hallOf(game, hall), mark: markOf(mark) };
  if (typeof on !== "boolean") throw wrong("on", "On is true or false.");
  return { place, by: by === undefined ? null : markOf(by), flare: on ? { name: nameOf(name), mod: modOf(mod) } : null };
}

/** Takes only what is known and checked. Everything else in the message is dropped. */
export function readWish(body: Record<string, unknown>): Wish {
  const { game, server, hall, quest = null, rank = null, counted = false, name, mod = null } = body;
  if (!isGame(game)) throw wrong("game", "This game has no SOS yet.");
  const host = serverOf(server), place = hallOf(game, hall);
  if (typeof counted !== "boolean") throw wrong("counted", "Counted is true or false.");
  if (quest !== null) questOf(game, quest);
  if (rank !== null && !(typeof rank === "string" && RANKS.includes(rank))) throw wrong("rank", "The rank is low, high or g.");
  return { game, server: host, hall: place, quest: quest as number | null, rank, stage: stageOf(body.stage ?? "hall"), free: freePlaces(body.free), counted, name: nameOf(name), mod: modOf(mod) };
}
