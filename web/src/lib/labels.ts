import type { Counter, Level, Part, Rank, SpotKind } from "./types";

export const RANKS: Record<Rank, string> = {
  village: "Village", low: "Low Rank", high: "High Rank", g: "G Rank", event: "Event", treasure: "Treasure Hunt", training: "Training",
};
export const RANK_ORDER = Object.keys(RANKS) as Rank[];
export const RANK_TEXT: Record<Rank, string> = {
  village: "Quests of the Village Chief", low: "Gathering Hall, Low Rank", high: "Gathering Hall, High Rank", g: "Gathering Hall, G Rank",
  event: "Event quests in the Gathering Hall", treasure: "Treasure hunts with Treshi", training: "Training school",
};

/** The hall's ranks as the drop tables name them. */
export const HALL_OF: Partial<Record<Level, Rank>> = { low: "low", middle: "high", high: "g" };

/** How far a hunter must be for an item: where its easiest source is. */
export const STAGES = ["Village quests", "Low Rank and training", "High Rank and Village 6★", "G Rank"];
export const stageOf = ({ counter, stars, level }: { counter: Counter; stars: number; level: Level }): number =>
  counter === "hall" ? (stars < 4 ? 1 : stars < 6 ? 2 : 3) : counter === "training" || counter === "treasure" ? 1
    : counter === "village" ? (stars < 6 ? 0 : 2) : level === "low" ? 1 : level === "middle" ? 2 : 3;

type Listed = { counter: Counter; stars: number; level: Level };

/** Where a quest is offered. In the hall the stars decide. */
export const rankOf = ({ counter, stars }: Listed): Rank => (counter === "hall" ? (stars < 4 ? "low" : stars < 6 ? "high" : "g") : counter);

/** Whose drops a quest gives: in the hall three quests have those of a lower rank. */
export const dropRank = (counter: Counter, level: Level): Rank => (counter === "hall" ? HALL_OF[level]! : counter);

/** The hall's rank whose drops a quest has, where that is not plain from its own. */
export const dropsLike = ({ counter, stars, level }: Listed) =>
  HALL_OF[level] && (counter === "event" || (counter === "village" && level !== "low") || (counter === "hall" && HALL_OF[level] !== rankOf({ counter, stars, level }))) ? `${RANKS[HALL_OF[level]]} drops` : null;

/** Ranks in order. An event with the drops of a rank that is there already adds nothing. */
export function ranksOf(quests: { counter: Counter; level: Level }[]): Rank[] {
  const found = new Set(quests.map((q) => dropRank(q.counter, q.level)));
  if (quests.filter((q) => q.counter === "event").every((q) => found.has(HALL_OF[q.level]!))) found.delete("event");
  return RANK_ORDER.filter((rank) => found.has(rank));
}

export const SPOTS: Record<SpotKind, string> = { gathering: "Gathering", mining: "Mining", "bug catching": "Bug catching" };

export const CLASSES = [
  { name: "Great Sword", slug: "great-sword" }, { name: "Sword and Shield", slug: "sword-and-shield" },
  { name: "Dual Blades", slug: "dual-blades" }, { name: "Hammer", slug: "hammer" }, { name: "Lance", slug: "lance" },
  { name: "Light Bowgun", slug: "light-bowgun" }, { name: "Heavy Bowgun", slug: "heavy-bowgun" },
] as const;
export const classSlug = (name: string) => CLASSES.find((c) => c.name === name)!.slug;

export const PARTS: Record<Part, string> = { head: "Head", chest: "Chest", arms: "Arms", waist: "Waist", legs: "Legs" };
export const PART_ORDER = Object.keys(PARTS) as Part[];

export const DAMAGE = ["Cut", "Impact", "Shot", "Fire", "Water", "Thunder", "Dragon"] as const;
export const ELEMENTS = ["Fire", "Water", "Thunder", "Dragon"] as const;

/** The kinds of monsters, as the hunters' guild sorts them. */
export const KINDS = {
  "Flying wyverns": ["rathian", "pink-rathian", "gold-rathian", "rathalos", "azure-rathalos", "silver-rathalos", "khezu", "red-khezu", "basarios", "gravios", "black-gravios",
    "diablos", "black-diablos", "monoblos", "white-monoblos"],
  "Bird wyverns": ["yian-kut-ku", "blue-yian-kut-ku", "yian-garuga", "gypceros", "purple-gypceros", "velocidrome", "gendrome", "iodrome", "velociprey", "white-velociprey", "genprey", "ioprey"],
  "Elder dragons": ["kirin", "fatalis", "crimson-fatalis", "lao-shan-lung", "azure-lao-shan-lung"],
  "Piscine wyverns": ["plesioth", "green-plesioth", "cephadrome", "cephalos"],
  "Fanged beasts": ["bullfango"],
  Herbivores: ["aptonoth", "apceros", "kelbi", "mosswine"],
  Lynians: ["felyne", "melynx"],
  Neopterons: ["vespoid", "hornetaur"],
};

export const areaName = (area: number) => (area === 0 ? "Camp" : `Area ${area}`);

export const money = (zenny: number) => `${zenny.toLocaleString("en-US")}z`;

export const plural = (n: number, one: string, many = `${one}s`) => `${n.toLocaleString("en-US")} ${n === 1 ? one : many}`;

export const carveCount = (carves: number | null) =>
  carves === null ? "From each piece that falls off in the fight" : `${plural(carves, "carve")}, one item each`;

/** Not in a file of the browser: the pages of the items are made on the server. */
export const chanceText = (percent: number) => `${percent < 1 ? "<1" : percent}%`;

export const capital = (text: string) => text.charAt(0).toUpperCase() + text.slice(1);

export const signed = (n: number) => (n > 0 ? `+${n}` : String(n).replace("-", "−"));

const GRADES = ["little", "some", "much", "most"] as const;
export type Grade = (typeof GRADES)[number];

export const GRADE_TEXT: Record<Grade, string> = { little: "text-little", some: "text-some", much: "text-much", most: "text-most" };
/** On the 3D models: red, green and blue. */
export const GRADE_PAINT: Record<Grade, [number, number, number]> = { little: [0.38, 0.46, 0.68], some: [0.9, 0.9, 0.88], much: [1, 0.8, 0.15], most: [1, 0.36, 0.1] };

/** How good a hitzone is, with the limits the mod uses for its drawings and damage numbers. */
export function grade(damage: number, kind: number): Grade {
  const limits = kind < 3 ? [25, 45, 70] : [10, 20, 30];
  return GRADES[limits.filter((limit) => damage >= limit).length];
}

/** The kinds of items, by the game's own icons. */
const GROUPS: [string, number[]][] = [
  ["Fish and meat", [3, 5]], ["Plants, mushrooms and seeds", [12, 15, 18, 28]],
  ["Bugs", [20, 32]], ["Ore and gems", [27, 1]], ["Bones, shells and scales", [9, 10, 23]], ["Hides", [14]], ["Fangs, claws and horns", [31]],
  ["Eggs", [25]], ["Coins and tickets", [34, 37]], ["Books", [36]],
];
export const itemGroup = ({ kind, icon }: { kind: number; icon: number }): string =>
  kind === 2 ? "Ammunition" : kind === 1 ? "Used in the hunt" : GROUPS.find(([, icons]) => icons.includes(icon))?.[0] ?? "Other";
export const ITEM_GROUPS = ["Used in the hunt", "Ammunition", ...GROUPS.map(([name]) => name), "Other"];
