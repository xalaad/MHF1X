// How the game hands out what a hunt gives. The numbers are those of the game's own code, see docs/SPEC.md, "Rewards".
import type { Drop, ItemName } from "./types";

/** Something a hunt pays out. quest: the quest's own rewards. one: a single item. carve: one item for each carve. */
export interface Haul {
  id: string;
  title: string;
  how: "quest" | "one" | "carve";
  times: number;
  drops: Drop[];
  always: { item: number; count: number } | null;
  /** Whether it counts from the start. */
  on: boolean;
}

export interface Got {
  item: ItemName;
  count: number;
  chance: number;
}

const SURE = 3;
const MORE = 6;
const ONE_MORE = 22 / 32; // without a luck skill

function pick(drops: Drop[], random: () => number): Got[] {
  let at = random() * drops.reduce((sum, drop) => sum + drop.chance, 0);
  const found = drops.find((drop) => (at -= drop.chance) < 0) ?? drops.at(-1);
  return found?.item ? [{ ...found, item: found.item }] : [];
}

/** What one hunter gets this time. */
export function roll({ how, times, drops, always }: Haul, random = Math.random): Got[] {
  if (how !== "quest") return Array.from({ length: times }, () => pick(drops, random)).flat();
  const sure = drops.find((d) => d.item?.id === always?.item && d.count === always?.count);
  let draws = SURE;
  while (draws < SURE + MORE && random() < ONE_MORE) draws++;
  return [...(sure?.item ? [{ ...sure, item: sure.item, chance: 100 }] : []), ...Array.from({ length: draws }, () => pick(drops, random)).flat()];
}

/** The chance in percent to get a row at least once in a quest, from its chance in percent for each reward. */
export function perQuest(chance: number): number {
  const miss = 1 - chance / 100;
  let never = 0;
  for (let more = 0; more <= MORE; more++) never += ONE_MORE ** more * (more < MORE ? 1 - ONE_MORE : 1) * miss ** (SURE + more);
  return 100 * (1 - never);
}

export const roundChance = (percent: number) => (percent >= 99.5 && percent < 100 ? "over 99%" : percent < 1 ? "under 1%" : `${Math.round(percent)}%`);
