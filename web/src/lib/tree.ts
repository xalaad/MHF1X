// Lays out the upgrades of a weapon class: each step to the right is an upgrade, each tree is below the one before.

export interface Knot {
  id: number;
  into: number[];
}

export interface Placed {
  column: number;
  row: number;
}

export interface Layout {
  places: Map<number, Placed>;
  edges: [from: number, to: number][];
  columns: number;
  rows: number;
  /** Every weapon right after the one it is made from, for a list. */
  order: number[];
}

export function layTree(knots: Knot[]): Layout {
  const byId = new Map(knots.map((knot) => [knot.id, knot]));
  const reached = new Set(knots.flatMap((knot) => knot.into));
  const roots = [...knots].sort((a, b) => Number(reached.has(a.id)) - Number(reached.has(b.id)) || Number(!a.into.length) - Number(!b.into.length));

  // Three pairs of weapons turn into each other. The step that closes such a circle is left out here
  const edges: Layout["edges"] = [];
  const state = new Map<number, "open" | "done">();
  const order: number[] = [];
  const walk = (id: number) => {
    state.set(id, "open");
    for (const to of byId.get(id)!.into) {
      if (!byId.has(to) || state.get(to) === "open") continue;
      edges.push([id, to]);
      if (!state.has(to)) walk(to);
    }
    state.set(id, "done");
    order.unshift(id);
  };
  for (const { id } of roots) if (!state.has(id)) walk(id);

  const columns = new Map(knots.map(({ id }) => [id, 0]));
  const after = Map.groupBy(edges, ([from]) => from);
  for (const id of order) for (const [, to] of after.get(id) ?? []) columns.set(to, Math.max(columns.get(to)!, columns.get(id)! + 1));

  // Each branch is moved up until it touches the one above it, so that the map has no big holes
  type Branch = { rows: Map<number, number>; low: number[]; high: number[] }; // the rows it uses, by column
  const placed = new Set<number>();
  const below = (upper: Branch, lower: Branch) => {
    let shift = 0;
    lower.low.forEach((low, column) => { if (upper.high[column] !== undefined) shift = Math.max(shift, upper.high[column] + 1 - low); });
    for (const [id, row] of lower.rows) upper.rows.set(id, row + shift);
    lower.low.forEach((low, column) => {
      upper.low[column] = Math.min(upper.low[column] ?? Infinity, low + shift);
      upper.high[column] = Math.max(upper.high[column] ?? -1, lower.high[column] + shift);
    });
    return shift;
  };
  const branch = (id: number): Branch => {
    placed.add(id);
    const column = columns.get(id)!;
    const whole: Branch = { rows: new Map(), low: [], high: [] };
    let last = 0;
    for (const [, to] of after.get(id) ?? []) {
      // A weapon with two ways to it hangs on the later one, so that lines don't run backwards
      if (!placed.has(to) && columns.get(to) === column + 1) last = below(whole, branch(to));
    }
    whole.rows.set(id, 0);
    whole.low[column] = 0;
    whole.high[column] = last; // the line to its last upgrade needs the room beside it
    return whole;
  };
  const all: Branch = { rows: new Map(), low: [], high: [] };
  for (const { id } of roots) if (!placed.has(id) && !columns.get(id)) below(all, branch(id));
  const places = new Map([...all.rows].map(([id, row]): [number, Placed] => [id, { column: columns.get(id)!, row }]));
  return { order: [...placed], places, edges, columns: 1 + Math.max(...columns.values()), rows: 1 + Math.max(...all.high.filter((row) => row !== undefined)) };
}

/** A weapon and all that can come before it. */
export function wayBack(id: number, edges: Layout["edges"]): Set<number> {
  const found = new Set([id]);
  for (const at of found) for (const [from, to] of edges) if (to === at) found.add(from);
  return found;
}

/** Knots that hang together, each group as a tree of its own. Links to knots that aren't there don't count. */
export function families<K extends Knot>(knots: K[]): K[][] {
  const head = new Map(knots.map(({ id }) => [id, id]));
  const headOf = (id: number): number => (head.get(id) === id ? id : headOf(head.get(id)!));
  for (const { id, into } of knots) for (const to of into) if (head.has(to)) head.set(headOf(to), headOf(id));
  return [...Map.groupBy(knots, ({ id }) => headOf(id)).values()];
}
