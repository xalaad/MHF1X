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

/** The rarest piece names the colour of a set, the hardest one how far the hunter has to be. null: a piece no smith makes. */
export const rarityOf = (pieces: Piece[]) => Math.max(1, ...pieces.map((p) => p.rarity));
export const stageOfAll = (pieces: Piece[]) => (pieces.some((p) => p.stage === null) ? null : Math.max(0, ...pieces.map((p) => p.stage!)));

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
const RESULTS = 30;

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

export interface Mix {
  pieces: Piece[];
  /** Where one has all of its materials, see STAGES. */
  stage: number;
  /** A set of the game, worn whole. */
  name: string | null;
  /** The pieces that bring the skill, with their points for each wish. The others are free to choose. */
  carriers: { piece: Piece; points: number[] }[];
}

export interface Reached {
  /** The best set: its defense, corrected for its other skills. */
  worth: number;
  /** The fewest pieces that bring the skills. */
  carriers: number;
}

export const NOTHING_YET: Reached = { worth: 0, carriers: PART_ORDER.length + 1 };
const FREE = 1000;    // more than any defense: finds the set with the most pieces that are free to choose
const PER_STAGE = 4;
const GOOD = 0.06;    // what one more skill is worth, and what a bad one costs: parts of the defense
const BAD = 0.12;

/**
 * Sets for the wishes from what the smith makes, and from what the hunter owns, for one stage of the game. Besides the
 * best one it finds sets that do without one of its pieces, and the game's own sets that have the skills already.
 * before: what the easier stages have. Only what is stronger, or needs fewer pieces, is worth going further for.
 */
export function mixesAt(stage: number, pieces: Piece[], wishes: Wish[], trees: Tree[], whole: { name: string; pieces: number[] }[], owned: Set<number>, before = NOTHING_YET): { mixes: Mix[]; reached: Reached } {
  const torso = trees.find((t) => t.slug === TORSO_INC)!.id;
  const stageOf = (piece: Piece) => (owned.has(piece.id) ? 0 : piece.stage);
  const usable = pieces.filter((piece) => (stageOf(piece) ?? Infinity) <= stage);
  const outfitOf = (set: Piece[]): Outfit => Object.fromEntries(set.map((piece) => [piece.part, piece]));
  const worth = (set: Piece[]) => {
    const { defense, trees: all } = addUp(outfitOf(set), trees);
    return defense * (1 + GOOD * (all.filter((t) => t.skill && t.good).length - wishes.length) - BAD * all.filter((t) => t.skill && !t.good).length);
  };
  const mixOf = (set: Piece[], name: string | null = null): Mix => {
    const outfit = outfitOf(set);
    return {
      pieces: set, name, stage: Math.max(...set.map((piece) => stageOf(piece)!)),
      carriers: set.map((piece) => ({ piece, points: wishes.map(({ tree }) => pointsOf(piece, outfit, torso).reduce((sum, [t, n]) => (t === tree ? sum + n : sum), 0)) }))
        .filter(({ points }) => points.some((n) => n > 0)),
    };
  };
  const bestOf = (from: Piece[]) => findSets(from, wishes, torso).map((set) => ({ set, worth: worth(set) })).sort((a, b) => b.worth - a.worth)[0];

  const first = bestOf(usable);
  if (!first) return { mixes: [], reached: before };
  // The same search, with every piece that has nothing to do with the skills worth more than any defense
  const brings = (piece: Piece) => piece.skills.some(([t, n]) => t === torso || (n > 0 && wishes.some(({ tree }) => tree === t)));
  const real = new Map(usable.map((piece) => [piece.id, piece]));
  const [few] = findSets(usable.map((piece) => (brings(piece) ? piece : { ...piece, defense: piece.defense + FREE })), wishes, torso);
  const fewest = mixOf(few.map((piece) => real.get(piece.id)!));
  const others = mixOf(first.set).carriers.flatMap(({ piece }) => bestOf(usable.filter((p) => p.id !== piece.id)) ?? []);
  const fewIsNew = fewest.carriers.length < before.carriers || (fewest.carriers.length === before.carriers && worth(fewest.pieces) > before.worth);
  const seen = new Set<string>();
  const stronger = [first, ...others.sort((a, b) => b.worth - a.worth)].filter((found) => found.worth > before.worth).map(({ set }) => mixOf(set));
  const mixed = [...stronger.slice(0, 1), ...(fewIsNew ? [fewest] : []), ...stronger.slice(1)].filter((mix) => {
    const key = mix.carriers.map(({ piece }) => piece.id).sort().join();
    return mix.stage === stage && !seen.has(key) && seen.add(key);
  }).slice(0, PER_STAGE);

  const complete = whole.flatMap(({ name, pieces: ids }) => {
    const set = ids.flatMap((id) => real.get(id) ?? []);
    if (set.length !== ids.length || set.length < 2) return [];
    const totals = addUp(outfitOf(set), trees).trees;
    const reached = wishes.every((wish) => (totals.find((t) => t.tree.id === wish.tree)?.points ?? 0) >= wish.points);
    return reached ? [mixOf(set, name)] : [];
  }).filter((mix) => mix.stage === stage);
  const same = (a: Mix, b: Mix) => a.pieces.length === b.pieces.length && a.pieces.every((piece) => b.pieces.includes(piece));
  return { mixes: [...complete, ...mixed.filter((mix) => !complete.some((other) => same(mix, other)))], reached: { worth: Math.max(before.worth, first.worth), carriers: Math.min(before.carriers, fewest.carriers.length) } };
}
