export type Level = "low" | "middle" | "high" | "training" | "tutorial" | "special";
export type Counter = "village" | "hall" | "treasure" | "event" | "training";
/** Where a quest is taken, as hunters say it. It decides what everything in it gives. */
export type Rank = "village" | "low" | "high" | "g" | "event" | "treasure" | "training";
export type SpotKind = "gathering" | "mining" | "bug catching";
export type Part = "head" | "chest" | "arms" | "waist" | "legs";
export type Gender = "male" | "female";
export type Hunter = "blademaster" | "gunner";

/** An item as it is named in a list. */
export interface ItemName {
  id: number;
  slug: string;
  name: string;
  rarity: number;
  /** Its place in the picture with all icons, and the row there. */
  icon: number;
  tint: number;
}

/** An item in the list of all. kind: 1 = used in the hunt, 2 = shot. */
export interface ItemRow extends ItemName {
  text: string;
  kind: number;
  carry: number;
  buy: number;
  sell: number;
}

/** A row of a drop table. No item means that the hunter gets nothing. */
export interface Drop {
  item: ItemName | null;
  count: number;
  chance: number;
}

export interface Cost {
  item: ItemName;
  count: number;
}

export interface QuestLine {
  id: number;
  slug: string;
  name: string;
  counter: Counter;
  stars: number;
  level: Level;
  /** An event that is in the Gathering Hall too, or the other way round. */
  twin: number | null;
  place: string;
  goal: string;
  reward: number;
  monsters: string[];
  /** The same monsters for their pictures. */
  prey: string[];
  /** A small monster that the goal is about. */
  named: string | null;
  /** Two of the others that one meets there. */
  met: string[];
}

export interface MonsterLine {
  slug: string;
  name: string;
  large: boolean;
  /** The best elements against it, if it has hitzones. */
  best: string[];
  /** Of its model, in metres. */
  long: number;
  high: number;
  quests: number;
}

export interface Zones {
  state: "normal" | "broken" | "hardened";
  best: string[];
  /** damage: cut, impact, shot, fire, water, thunder, dragon. row: its number in the model. */
  rows: { part: string; row: number; damage: number[] }[];
}

/** Where an item comes from, one line for each way. */
export interface Source {
  kind: "carve" | "reward" | "spot" | "gift" | "mix" | "shop" | "supply";
  title: string;
  note: string;
  path: string | null;
  /** In which quests. None if it has nothing to do with them. */
  ranks: Rank[];
  /** Of the quest, if it is one. */
  stars?: number;
  count: number;
  chance: number | null;
}

export interface Use {
  name: string;
  kind: string;
  path: string;
  picture: string | null;
  upgrade: boolean;
  count: number;
  /** For what is combined from it: its icon. */
  item?: { icon: number; tint: number };
}

export interface ItemDetails extends ItemRow {
  sources: Source[];
  uses: Use[];
}

/** A piece of armor for the hunter's builder. skills: [tree, points]. looks: its models for men and women. */
export interface Piece {
  id: number;
  slug: string;
  name: string;
  part: Part;
  rarity: number;
  defense: number;
  resistance: [number, number, number, number];
  blademaster: boolean;
  gunner: boolean;
  looks: [number | null, number | null];
  skills: [number, number][];
  /** Materials: [item, count]. */
  needs: [number, number][];
  forge: number;
  /** How far one must be to have all materials, see STAGES. null: the smith doesn't make it. */
  stage: number | null;
}

export interface Tree {
  id: number;
  slug: string;
  name: string;
  skills: { points: number; name: string }[];
}

export interface Found {
  name: string;
  kind: "Monster" | "Quest" | "Weapon" | "Armor" | "Skill" | "Item";
  note: string;
  path: string;
  picture: string;
}

/** One material: item, how many, name. */
export type Need = [item: number, count: number, name: string];

/** A weapon at the smith. from: the weapons it can be upgraded from. */
export interface Craft {
  id: number;
  slug: string;
  name: string;
  class: string;
  model: number;
  rarity: number;
  forge: number;
  create: [number, number][];
  upgrade: [number, number][];
  from: number[];
}

/** What a hunter still needs, and the quests that give most of it. */
export interface HuntPlan {
  needs: (Cost & { best: Source | null })[];
  quests: { slug: string; name: string; counter: Counter; stars: number; level: Level; monsters: string[]; gives: { item: string; chance: number; how: string }[] }[];
}

export interface Kitchen {
  /** By the number of cats at work - 1, the group of each of the 15 foods. */
  groups: number[][];
  /** Their names, in the same order. */
  foods: string[][];
  /** What the cats say about a meal. */
  comments: string[];
  /** [stat, amount, stat, amount, comment]: 28 pairs of groups for each number of cats. */
  effects: number[][];
  tastes: number[][];
  /** Three skills, then the row of weights at level 1, 4 and 7. */
  sets: number[][];
  weights: number[][];
  points: number[];
  levels: number[];
  experience: number[];
  skills: Record<string, string>;
}
