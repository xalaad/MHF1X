"use client";

import { kept } from "./kept";

/** Something a visitor wants to make or get, with all it needs. */
export interface Goal {
  key: string;
  name: string;
  note: string;
  path: string;
  picture: string | null;
  needs: { id: number; count: number }[];
  /** From the wishlist of the mod: it changes when the save is loaded again. */
  wish?: boolean;
}

interface Plan {
  goals: Goal[];
  /** Items they have already. */
  have: number[];
}

const EMPTY: Plan = { goals: [], have: [] };
const { read, write, use } = kept("hunt-plan", EMPTY);

export const usePlan = use;

const none = new Set<number>();
let marked: { goals: Goal[]; items: Set<number> } = { goals: EMPTY.goals, items: none };
/** All items that something on the wishlist needs. */
export function useWanted(): Set<number> {
  const { goals } = use();
  if (marked.goals !== goals) marked = { goals, items: new Set(goals.flatMap((g) => g.needs.map((n) => n.id))) };
  return marked.items;
}

export function toggleGoal(goal: Goal) {
  const { goals, have } = read();
  const without = goals.filter((g) => g.key !== goal.key);
  write({ goals: without.length === goals.length ? [...goals, goal] : without, have: without.length ? have : [] });
}

export function toggleHave(item: number) {
  const { goals, have } = read();
  write({ goals, have: have.includes(item) ? have.filter((i) => i !== item) : [...have, item] });
}

/** Puts the wishes of the game in the place of those that were loaded before. */
export function setWishes(wishes: Goal[]) {
  const { goals, have } = read();
  write({ goals: [...goals.filter((g) => !g.wish), ...wishes], have });
}

export const clearPlan = () => write(EMPTY);
