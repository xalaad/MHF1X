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

/** One way to reach the wishes with nothing that is not needed. The parts that are not in it are free. */
export interface Way {
  key: string;
  /** What each part has to bring, the chest first, and whether that is the chest's once more. */
  needs: { points: number[]; repeats: boolean }[];
  /** The pieces that are easiest to get for it. */
  outfit: Outfit;
  /** Where one has all of its materials, see STAGES. */
  stage: number;
}

export interface Found {
  ways: Way[];
  /** All pieces that can take the place of the one on this part, with the others of the outfit as they are. */
  options: (way: Way, outfit: Outfit, part: Part) => Piece[];
}

export const RAREST = 7;
/** The chest first: Torso Inc repeats its points. */
const PLACES = ["chest", ...PART_ORDER.filter((part) => part !== "chest")] as Part[];

/** What a piece brings for each wish. */
const worthOf = (piece: Piece, wishes: Wish[]) => wishes.map(({ tree }) => piece.skills.reduce((sum, [t, n]) => (t === tree ? sum + n : sum), 0));
export const pointsFor = (piece: Piece, chest: Piece | undefined, wishes: Wish[], torso: number) =>
  piece.skills.some(([tree]) => tree === torso) ? (chest ? worthOf(chest, wishes) : wishes.map(() => 0)) : worthOf(piece, wishes);

/**
 * Every way to reach all wishes, the same as asm/search.asm finds in the game. Pieces of a part that bring the same
 * points are one class, and a way says which points each part has to bring. Where a place could do with less, or
 * without a piece, that is a way of its own. On each place fits every piece with at least its points, as long as
 * all the others are still needed: so every set with nothing to spare belongs to a way, and only such sets are shown.
 */
export function findWays(pieces: Piece[], wishes: Wish[], torso: number, owned: Set<number> = new Set()): Found {
  type Points = number[];
  const none: Points = wishes.map(() => 0);
  const enough = (sum: Points) => sum.every((n, i) => n >= wishes[i].points);
  const covers = (a: Points, b: Points) => a.every((n, i) => n >= b[i]);
  const add = (a: Points, b: Points, times = 1) => a.map((n, i) => n + times * b[i]);
  const isNone = (points: Points) => points.every((n) => n === 0);
  const stageOf = (piece: Piece) => (owned.has(piece.id) ? 0 : piece.stage ?? Infinity);
  const usable = pieces.filter((piece) => stageOf(piece) < Infinity)
    .sort((a, b) => Number(owned.has(b.id)) - Number(owned.has(a.id)) || stageOf(a) - stageOf(b) || b.defense - a.defense || a.id - b.id);

  type Kind = { points: Points; repeats: boolean; pieces: Piece[] };
  const parts = PLACES.map((part) => {
    const kinds = new Map<string, Kind>();
    for (const piece of usable) {
      if (piece.part !== part) continue;
      const repeats = piece.skills.some(([tree]) => tree === torso);
      const points = repeats ? none : worthOf(piece, wishes);
      if (repeats ? part === "chest" : !points.some((n) => n > 0)) continue;
      const key = repeats ? "torso" : points.join();
      const kind = kinds.get(key);
      if (kind) kind.pieces.push(piece);
      else kinds.set(key, { points, repeats, pieces: [piece] });
    }
    const all = [...kinds.values()];
    return { kinds: all, classes: all.filter((kind) => !kind.repeats).map((kind) => kind.points), repeats: all.some((kind) => kind.repeats) };
  });

  const found: Way["needs"][] = [];
  for (const chest of [none, ...parts[0].classes]) {
    // Torso Inc is only worth trying where no class has the chest's points itself
    const repeating = parts.map(({ repeats, classes }) => repeats && !isNone(chest) && !classes.some((points) => points.join() === chest.join()));
    const choices = parts.map(({ classes }, at) => (at ? [none, ...classes, ...(repeating[at] ? [chest] : [])] : [none, ...classes]));
    const rest = choices.map((_, at) => none.map((_, i) => choices.slice(at + 1).reduce((sum, list) => sum + Math.max(...list.map((points) => points[i])), 0)));
    const values: Points[] = [chest];
    const isRepeated = (at: number) => at > 0 && repeating[at] && values[at] === chest;

    const spare = (sum: Points) => {
      const used = values.flatMap((points, at) => (isNone(points) ? [] : [at]));
      for (const at of used) {
        const times = at ? 1 : 1 + used.filter(isRepeated).length;
        for (const less of choices[at]) {
          if (less !== values[at] && covers(values[at], less) && enough(add(add(sum, values[at], -times), less, times))) return true;
        }
      }
      // A piece can bring one skill and take from another: no part of the places may be enough either
      for (let mask = 1; mask < 2 ** used.length - 1; mask++) {
        const stay = used.filter((_, bit) => (mask >> bit) & 1);
        if (enough(stay.reduce((total, at) => (isRepeated(at) && stay[0] !== 0 ? total : add(total, values[at])), none))) return true;
      }
      return false;
    };
    const go = (at: number, sum: Points) => {
      if (!enough(add(sum, rest[at]))) return;
      if (enough(sum)) {
        if (!spare(sum)) found.push(PLACES.map((_, i) => ({ points: values[i] ?? none, repeats: isRepeated(i) })));
        return;
      }
      for (const points of choices[at + 1]) {
        values[at + 1] = points;
        go(at + 1, add(sum, points));
        values.length = at + 1;
      }
    };
    go(0, chest);
  }

  type Worn = { points: Points; repeats: boolean };
  /** Whether this kind can be worn at this place: everything is still enough there, and nothing is left over. */
  const suits = (needs: Way["needs"], worn: Worn[], at: number, kind: Worn) => {
    const chest = at ? worn[0].points : kind.points;
    const values = worn.map((one, i) => { const now = i === at ? kind : one; return now.repeats ? chest : now.points; });
    if (!values.every((points, i) => covers(points, needs[i].points))) return false;
    const used = needs.flatMap(({ points }, i) => (isNone(points) ? [] : [i]));
    for (let mask = 1; mask < 2 ** used.length - 1; mask++) {
      const stay = used.filter((_, bit) => (mask >> bit) & 1);
      const counts = stay.filter((i) => stay[0] === 0 || !(i === at ? kind : worn[i]).repeats);
      if (enough(counts.reduce((total, i) => add(total, values[i]), none))) return false;
    }
    return true;
  };
  const rank = new Map(usable.map((piece, i) => [piece.id, i]));

  const ways = found.map((needs) => {
    const worn: Worn[] = [...needs];
    const outfit: Outfit = {};
    needs.forEach((need, at) => {
      if (isNone(need.points)) return;
      let best: Kind | undefined;
      for (const kind of parts[at].kinds) if ((!best || rank.get(kind.pieces[0].id)! < rank.get(best.pieces[0].id)!) && suits(needs, worn, at, kind)) best = kind;
      worn[at] = best!;
      outfit[PLACES[at]] = best!.pieces[0];
    });
    const best = Object.values(outfit);
    return {
      way: { key: needs.map(({ points, repeats }) => `${points}${repeats ? "t" : ""}`).join("|"), needs, outfit, stage: Math.max(...best.map(stageOf)) }, pieces: best.length,
      missing: best.filter((piece) => !owned.has(piece.id)).length, defense: best.reduce((sum, piece) => sum + piece.defense, 0),
    };
  }).sort((a, b) => a.way.stage - b.way.stage || a.pieces - b.pieces || a.missing - b.missing || b.defense - a.defense).map(({ way }) => way);

  const kindOf = (piece: Piece | undefined): Worn => (piece ? { points: worthOf(piece, wishes), repeats: piece.skills.some(([tree]) => tree === torso) } : { points: none, repeats: false });
  const options = ({ needs }: Way, outfit: Outfit, part: Part) => {
    const at = PLACES.indexOf(part);
    const worn = PLACES.map((name) => kindOf(outfit[name]));
    return parts[at].kinds.filter((kind) => suits(needs, worn, at, kind)).flatMap((kind) => kind.pieces).sort((a, b) => rank.get(a.id)! - rank.get(b.id)!);
  };
  return { ways, options };
}
