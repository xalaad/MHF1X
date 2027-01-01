import type { Core } from "../core.ts";

/** What stays of ended calls: numbers only, nothing about a hunter or a hall. */
export function numbers(core: Core) {
  const of = (what: string) => core.sql.exec<{ what: string; n: number }>("SELECT what, n FROM counts WHERE day = 'all' AND what LIKE ? ORDER BY n DESC, what LIMIT 10", `${what} %`).toArray();
  const all = (what: string) => core.sql.exec<{ n: number }>("SELECT n FROM counts WHERE day = 'all' AND what = ?", what).toArray()[0]?.n ?? 0;
  return {
    calls: all("calls"), answers: all("answers"),
    days: core.sql.exec<{ day: string; calls: number; answers: number }>("SELECT day, sum(iif(what = 'calls', n, 0)) calls, sum(iif(what = 'answers', n, 0)) answers FROM counts WHERE day != 'all' GROUP BY day ORDER BY day DESC LIMIT 30").toArray(),
    quests: of("quest").map(({ what, n }) => ({ game: what.split(" ")[1], quest: Number(what.split(" ")[2]), calls: n })),
    servers: of("server").map(({ what, n }) => ({ server: what.slice(7), calls: n })),
  };
}
