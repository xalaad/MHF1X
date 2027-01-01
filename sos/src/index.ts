import { Board } from "./board.ts";
import type { Answer } from "./core.ts";
import { type Call, freePlaces, type Hunt, isGame, readFlare, readHunt, readWish, Refused, secretWorld, serverOf, stageOf } from "./rules.ts";

export { Board };

const LONGEST_MESSAGE = 1024;
const HEADERS = { "Access-Control-Allow-Origin": "*", "Cache-Control": "no-store", "X-Content-Type-Options": "nosniff" };
const json = (value: unknown, status = 200, more = {}) => Response.json(value, { status, headers: { ...HEADERS, ...more } });

/** Many who ask at the same moment get one answer, without waking the list each time. */
let numbers: { at: number; stats: object } | undefined;
let seen: { at: number; calls: Promise<Call[]> } | undefined;
let running: { at: number; all: Promise<Hunt[]> } | undefined;

/** For the game: a line for each flare, those on its own server first, and for each quest there. Not on a public server ("-"): only the flares. A capital letter for the stage: it takes a password. The dot says that nothing is missing. */
const MOST_FLARES = 20, MOST_QUESTS = 40;
function lines(calls: (Call & { names: string[] })[], hunts: Hunt[], server: string, version: number, now: number): string {
  const near = [...calls].sort((a, b) => Number(b.server === server) - Number(a.server === server));
  return [
    ...near.slice(0, MOST_FLARES).map((c) => `S ${c.id} ${c.server} ${c.hall} ${c.quest ?? 0} ${c.stage[0]} ${c.free} ${Number(c.counted ?? false)} ${Math.max(0, Math.floor((now - c.since) / 1000))} ${[c.name, ...c.names].join(",")}`),
    ...hunts.slice(0, MOST_QUESTS).map((h) => `Q ${h.hall} ${h.mark} ${h.quest} ${h.locked ? h.stage[0].toUpperCase() : h.stage[0]} ${h.hunters} ${h.size} ${h.ends === null ? 0 : Math.max(0, Math.floor((h.ends - now) / 1000))}${h.names?.length ? ` ${h.names.join(",")}` : ""}`),
    `V ${version}`, ".", "",
  ].join("\n");
}

async function message(request: Request): Promise<Record<string, unknown>> {
  // JSON only: a page elsewhere cannot send that for a visitor without asking first
  if (!request.headers.get("Content-Type")?.startsWith("application/json")) throw new Refused(415, "no-json", "Send JSON.");
  const size = Number(request.headers.get("Content-Length") ?? NaN);
  if (!(size <= LONGEST_MESSAGE)) throw new Refused(413, "too-long", "The message is too long.");
  let body: unknown;
  try { body = await request.json(); } catch { throw new Refused(400, "no-json", "Send JSON."); }
  if (typeof body !== "object" || body === null || Array.isArray(body)) throw new Refused(400, "no-json", "Send a JSON object.");
  return body as Record<string, unknown>;
}
const keyOf = (request: Request) => request.headers.get("Authorization")?.match(/^Bearer (\S{1,200})$/)?.[1] ?? "";

async function isOwner(key: string, env: Env) {
  if (!env.ADMIN_KEY || !key) return false;
  const [a, b] = await Promise.all([key, env.ADMIN_KEY].map((text) => crypto.subtle.digest("SHA-256", new TextEncoder().encode(text))));
  return crypto.subtle.timingSafeEqual(a, b);
}

async function route(request: Request, env: Env): Promise<Response> {
  const url = new URL(request.url), ip = request.headers.get("CF-Connecting-IP") ?? "", { method } = request;
  const board = () => env.BOARD.get(env.BOARD.idFromName("all"));
  const out = <T>(answer: Answer<T>, status = 200) => {
    if (!answer.ok) throw new Refused(answer.status, answer.code, answer.text);
    seen = undefined;
    return json(answer.value, status);
  };
  if (method === "OPTIONS") return new Response(null, { status: 204, headers: { ...HEADERS, "Access-Control-Allow-Methods": "GET, POST, PUT, DELETE", "Access-Control-Allow-Headers": "Authorization, Content-Type", "Access-Control-Max-Age": "86400" } });
  if (!(await env.LIMIT.limit({ key: ip })).success) throw new Refused(429, "too-often", "Too many questions. Wait a minute.");

  const game = url.searchParams.get("game");
  if (game !== null && !isGame(game)) throw new Refused(400, "wrong-game", "This game has no SOS yet.");
  if (url.pathname === "/v1/live" && method === "GET") {
    if (request.headers.get("Upgrade")?.toLowerCase() !== "websocket") throw new Refused(426, "no-websocket", "This address is for WebSocket.");
    return board().fetch(request);
  }
  const now = Date.now();
  const allCalls = () => {
    if (!seen || now - seen.at > 3000) {
      const calls = Promise.resolve(board().list()), mine = { at: now, calls };
      seen = mine;
      calls.catch(() => { if (seen === mine) seen = undefined; });
    }
    return seen;
  };
  const allHunts = () => {
    if (!running || now - running.at > 3000) {
      const all = Promise.resolve(board().hunts()), mine = { at: now, all };
      running = mine;
      all.catch(() => { if (running === mine) running = undefined; });
    }
    return running;
  };
  if (url.pathname === "/v1/calls" && method === "GET") {
    const { at, calls } = allCalls();
    return json({ at, calls: (await calls).filter((call) => !game || call.game === game) });
  }
  if (url.pathname === "/v1/hunts" && method === "GET") {
    const { at, all } = allHunts();
    return json({ at, hunts: (await all).filter((hunt) => !game || hunt.game === game) });
  }
  if (url.pathname === "/v1/hunts" && method === "PUT") {
    const answer = await board().report(readHunt(await message(request), now), ip);
    running = undefined;
    return out(answer);
  }
  if (url.pathname === "/v1/flares" && method === "PUT") return out(await board().flare(readFlare(await message(request)), ip));
  if (url.pathname === "/v1/board" && method === "GET") {
    if (!game) throw new Refused(400, "wrong-game", "Which game?");
    const on = url.searchParams.get("server"), server = on === "-" ? "" : serverOf(on);
    const answer = await board().board(game, server, Number(url.searchParams.get("since") ?? NaN), secretWorld(game, url.searchParams.get("world")), ip);
    if (!answer.ok) throw new Refused(answer.status, answer.code, answer.text);
    const { calls, hunts, version } = answer.value;
    return new Response(lines(calls, hunts, server, version, Date.now()), { headers: { ...HEADERS, "Content-Type": "text/plain; charset=utf-8" } });
  }
  if (url.pathname === "/v1/calls" && method === "POST") return out(await board().add(readWish(await message(request)), ip), 201);
  if (url.pathname === "/v1/stats" && method === "GET") {
    if (!numbers || Date.now() - numbers.at > 60_000) numbers = { at: Date.now(), stats: await board().stats() };
    return json(numbers.stats);
  }
  const going = url.pathname.match(/^\/v1\/calls\/([0-9a-f]{16})\/coming$/)?.[1];
  if (going && method === "POST") return out(await board().come(going, ip));
  const id = url.pathname.match(/^\/v1\/calls\/([0-9a-f]{16})$/)?.[1];
  if (id && method === "PUT") {
    const { free, stage } = await message(request);
    return out(await board().keep(id, keyOf(request), { ...(free === undefined ? {} : { free: freePlaces(free) }), ...(stage === undefined ? {} : { stage: stageOf(stage) }) }));
  }
  if (id && method === "DELETE") {
    if (!(await isOwner(keyOf(request), env))) return out(await board().end(id, keyOf(request)));
    const hours = Number(url.searchParams.get("block") ?? 0);
    if (!(hours >= 0 && hours <= 8760)) throw new Refused(400, "wrong-block", "Block for 0 to 8760 hours.");
    return out(await board().remove(id, hours));
  }
  throw new Refused(404, "nothing-here", "There is nothing here.");
}

export default {
  async fetch(request, env): Promise<Response> {
    try { return await route(request, env); } catch (e) {
      if (e instanceof Refused) return json({ error: e.code, text: e.message }, e.status);
      console.error(e instanceof Error ? e.message : "failed");
      return json({ error: "failed", text: "Something went wrong. Try again soon." }, 500);
    }
  },
} satisfies ExportedHandler<Env>;
