// What a hunter's armor adds up to, and the search for sets with given skills: the same rules as in the game and the mod.
import { PART_ORDER } from "./labels.ts";
import type { Gender, Hunter, Part, Piece, Tree } from "./types";

export type Outfit = Partial<Record<Part, Piece>>;

/** Leaves the place out: an empty one in it would count as a piece. */
export const takeOff = (outfit: Outfit, part: Part): Outfit => Object.fromEntries(Object.entries(outfit).filter(([name]) => name !== part));

export interface Totals {
  defense: number;
  resistance: [number, number, number, number];
  /** By tree, those with most points first. skill: the one they are enough for. next: points of the next good one. */
  trees: { tree: Tree; points: number; skill: string | null; good: boolean; next: { points: number; name: string } | null }[];
}

export const TORSO_INC = "torso-inc";

export const fits = (piece: Piece, hunter: Hunter, gender: Gender) => piece[hunter] && piece.looks[gender === "male" ? 0 : 1] !== null;

/** Each piece with Torso Inc has the skill points of the chest instead of its own. */
const pointsOf = (piece: Piece, outfit: Outfit, torso: number) =>
  piece.skills.some(([tree]) => tree === torso) ? outfit.chest?.skills ?? [] : piece.skills;

export function skillOf(tree: Tree, points: number): string | null {
  const reached = tree.skills.filter((s) => (s.points > 0 ? points >= s.points : points <= s.points));
  return reached.length ? reached.reduce((a, b) => (Math.abs(b.points) > Math.abs(a.points) ? b : a)).name : null;
}

export function addUp(outfit: Outfit, trees: Tree[]): Totals {
  const torso = trees.find((t) => t.slug === TORSO_INC)!.id;
  const totals: Totals = { defense: 0, resistance: [0, 0, 0, 0], trees: [] };
  const points = new Map<number, number>();
  for (const piece of Object.values(outfit)) {
    totals.defense += piece.defense;
    piece.resistance.forEach((n, i) => { totals.resistance[i] += n; });
    for (const [tree, n] of pointsOf(piece, outfit, torso)) points.set(tree, (points.get(tree) ?? 0) + n);
  }
  for (const [id, n] of points) {
    const tree = trees.find((t) => t.id === id);
    if (!tree || !n) continue;
    const skill = skillOf(tree, n);
    // The game has some skills at several numbers of points under the same name: only something new counts
    const next = tree.skills.filter((s) => s.points > n && s.points > 0 && s.name !== skill).sort((a, b) => a.points - b.points)[0] ?? null;
    totals.trees.push({ tree, points: n, skill, good: n > 0, next });
  }
  totals.trees.sort((a, b) => Number(Boolean(b.skill)) - Number(Boolean(a.skill)) || b.points - a.points);
  return totals;
}

export interface Wish {
  tree: number;
  points: number;
}

export const skillKey = ({ tree, points }: Wish) => `${tree} ${points}`;

/** All skills worth looking for, by name. of: the tree, where its name says something else. */
export const goodSkills = (trees: Tree[]) => trees.flatMap((tree) => tree.skills.filter((s, i, all) => s.points > 0 && all.findIndex((o) => o.name === s.name) === i)
  .map((s) => ({ tree: tree.id, points: s.points, name: s.name, of: tree.name === s.name ? undefined : tree.name }))).sort((a, b) => a.name.localeCompare(b.name));

const PER_STATE = 4;
const RESULTS = 12;

/**
 * The sets with the best defense that reach all wishes. It goes through the parts one by one and keeps, for every sum
 * of points, only the best few. The chest comes first, because pieces with Torso Inc repeat its points.
 */
export function findSets(pieces: Piece[], wishes: Wish[], torso: number): Piece[][] {
  type State = { points: number[]; defense: number; chosen: Piece[] };
  const better = (a: State, b: State) => b.defense - a.defense;
  const worth = (piece: Piece) => wishes.map(({ tree }) => piece.skills.reduce((sum, [t, n]) => (t === tree ? sum + n : sum), 0));
  const best = (states: State[]) =>
    [...Map.groupBy(states, (s) => s.points.join()).values()].flatMap((same) => same.sort(better).slice(0, PER_STATE));

  const single = (part: Part) => pieces.filter((p) => p.part === part).map((p) => ({ piece: p, points: worth(p), torso: p.skills.some(([t]) => t === torso) }));
  const [chests, ...others] = (["chest", ...PART_ORDER.filter((p) => p !== "chest")] as Part[]).map(single);
  // Of pieces that give the same points, only the strongest can be part of one of the best sets
  const candidates = others.map((list) => [...Map.groupBy(list, (c) => `${c.torso} ${c.points}`).values()].flatMap((same) =>
    same.sort((a, b) => b.piece.defense - a.piece.defense).slice(0, PER_STATE)));
  const most = candidates.map((list) => wishes.map((_, i) => Math.max(0, ...list.map((c) => c.points[i]))));
  const results: State[] = [];
  const chestKinds = [...Map.groupBy(chests, (c) => c.points.join()).values()].flatMap((same) => same.sort((a, b) => b.piece.defense - a.piece.defense).slice(0, PER_STATE));
  for (const chest of chestKinds) {
    let states: State[] = [{ points: chest.points, defense: chest.piece.defense, chosen: [chest.piece] }];
    candidates.forEach((list, at) => {
      const next: State[] = [];
      for (const state of states) {
        for (const { piece, points, torso: repeats } of list) {
          const add = repeats ? chest.points : points;
          const sum = state.points.map((n, i) => n + add[i]);
          const possible = sum.every((n, i) => n + most.slice(at + 1).reduce((rest, m) => rest + Math.max(m[i], chest.points[i]), 0) >= wishes[i].points);
          // Points above the wish make no difference while no piece takes any away
          if (possible) next.push({ points: sum.map((n, i) => Math.min(n, wishes[i].points + 20)), defense: state.defense + piece.defense, chosen: [...state.chosen, piece] });
        }
      }
      states = best(next);
    });
    results.push(...states.filter((s) => s.points.every((n, i) => n >= wishes[i].points)));
  }
  return results.sort(better).slice(0, RESULTS).map((s) => s.chosen);
}
