// What a meal does, worked out the way the game rolls it. The same as asm/kitchen.asm in the mod.
import type { Kitchen } from "./types";

export interface Chef {
  /** Numbers of the rows in the game's tables. */
  taste: number;
  set: number;
  /** 1 to 9. */
  level: number;
}

export const GROUPS = ["Meat", "Vegetable", "Fish", "Bran", "Oil", "Milk", "Drink"];
export const STATS = ["", "Attack", "Defense", "Health", "Stamina"];
export const LEVELS = [1, 2, 3, 4, 5, 6, 7, 8, 9];
const ALL = 65362; // the values the game's random number can have

/** Which of the three rows of weights a cat of this level uses. */
export const rankOf = (level: number) => (level < 4 ? 0 : level < 7 ? 1 : 2);

/** A cat's three skills with their weights in percent. One set has a skill twice: it is counted together. */
export function skillsOf(kitchen: Kitchen, set: number, level: number): { id: number; weight: number }[] {
  const row = kitchen.sets[set];
  const weights = kitchen.weights[row[3 + rankOf(level)]];
  const sum = new Map<number, number>();
  row.slice(0, 3).forEach((id, i) => sum.set(id, (sum.get(id) ?? 0) + weights[i]));
  return [...sum].map(([id, weight]) => ({ id, weight }));
}

/** "FelyneDismantle[Hi]" -> "Dismantle (Hi)" */
export const felyneName = (kitchen: Kitchen, id: number) =>
  kitchen.skills[id].replace(/^Felyne ?/, "").replace(/([a-z])([A-Z])/g, "$1 $2").replace(/ ?\[H(i)?\]/, " (Hi)").replace(/ ?\[Lo?\]/, " (Lo)");

export const RARITIES = ["Common", "Uncommon", "Rare", "Very rare"];
/** The first level of each of the three rows of weights. */
export const RARITY_LEVELS = [1, 4, 7];
/** 0 to 3, by how often a skill comes up over all cats and levels. The same steps as asm/cats.asm. */
export function rarityOf(kitchen: Kitchen, id: number) {
  const shares = RARITY_LEVELS.flatMap((level) => kitchen.sets.map((_, set) => skillsOf(kitchen, set, level).find((s) => s.id === id)?.weight ?? 0));
  const often = shares.reduce((sum, share) => sum + share, 0) / shares.length;
  return often < 1.5 ? 3 : often < 2.3 ? 2 : often < 4 ? 1 : 0;
}

/** The chance that a cat brings a skill at all, from 0 to 1. The same group twice counts once. */
export function chanceOf(kitchen: Kitchen, chef: Chef, first: number, second: number) {
  const taste = kitchen.tastes[chef.taste];
  const points = taste[first] + (first === second ? 0 : taste[second]);
  return points > 0 ? (kitchen.points[points] * kitchen.levels[chef.level] * 7 + 6) / ALL : 0;
}

const effectRow = (kitchen: Kitchen, chefs: number, first: number, second: number) => {
  const [low, high] = [Math.min(first, second), Math.max(first, second)];
  return kitchen.effects[(chefs - 1) * 28 + (low * (15 - low)) / 2 + high - low];
};

export function effectOf(kitchen: Kitchen, chefs: number, first: number, second: number): { stat: string; amount: number }[] {
  const [stat1, amount1, stat2, amount2] = effectRow(kitchen, chefs, first, second);
  return [[stat1, amount1], [stat2, amount2]].filter(([stat]) => stat).map(([stat, amount]) => ({ stat: STATS[stat], amount }));
}

/** What the cats say when the meal is served. */
export const commentOn = (kitchen: Kitchen, chefs: number, first: number, second: number) => kitchen.comments[effectRow(kitchen, chefs, first, second)[4]];

/** The chance of any skill, and of each: every cat rolls on its own. From 0 to 1, the best first. */
export function skillChances(kitchen: Kitchen, chefs: Chef[], first: number, second: number) {
  let none = 1;
  const without = new Map<number, number>();
  for (const chef of chefs) {
    const chance = chanceOf(kitchen, chef, first, second);
    none *= 1 - chance;
    if (chance) for (const { id, weight } of skillsOf(kitchen, chef.set, chef.level)) without.set(id, (without.get(id) ?? 1) * (1 - (chance * weight) / 100));
  }
  return { any: 1 - none, skills: [...without].map(([id, miss]) => ({ id, chance: 1 - miss })).sort((a, b) => b.chance - a.chance) };
}

/** The two foods on the menu that give a skill (or any, without one) most often with these cats. The game doesn't take one food twice. */
export function bestMeal(kitchen: Kitchen, chefs: Chef[], skill: number | null): { first: number; second: number; chance: number } {
  const menu = kitchen.groups[Math.max(chefs.length, 1) - 1];
  let best = { first: 0, second: 1, chance: -1 };
  for (let first = 0; first < menu.length; first++) {
    for (let second = first + 1; second < menu.length; second++) {
      const { any, skills } = skillChances(kitchen, chefs, menu[first], menu[second]);
      const chance = skill === null ? any : skills.find((s) => s.id === skill)?.chance ?? 0;
      if (chance > best.chance) best = { first, second, chance };
    }
  }
  return best;
}

/** The menu changes with the number of cats: the same food's place on the new one, by its group and its place in that. */
export function moveFood(kitchen: Kitchen, food: number, from: number, to: number): number {
  const [before, after] = [kitchen.groups[from - 1], kitchen.groups[to - 1]];
  const place = food - before.indexOf(before[food]);
  return Math.min(after.indexOf(before[food]) + place, after.lastIndexOf(before[food]));
}

export const tasteName = (kitchen: Kitchen, taste: number) =>
  kitchen.tastes[taste].map((n, i) => ({ n, name: GROUPS[i] })).filter(({ n }) => n).sort((a, b) => b.n - a.n).map(({ n, name }) => `${name} ${"★".repeat(n)}`).join(", ") || "Nothing";
