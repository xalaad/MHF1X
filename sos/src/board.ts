import { DurableObject } from "cloudflare:workers";
import { Core } from "./core.ts";
import { Flares } from "./features/flares.ts";
import { Hunts } from "./features/hunts.ts";
import { numbers } from "./features/numbers.ts";
import { type Hunt, type readFlare, type readHunt, secretOf, type Wish } from "./rules.ts";

const MOST_LISTENERS = 5000;
const EACH_LISTENERS = 12;
const EACH_WORLDS = 10;       // private worlds that one address may ask for in ten minutes: nobody finds one by trying
const TEN_MINUTES = 600_000;

/** The one place where everything is kept. It sleeps while nothing happens; open connections stay. A new feature is a module in
 *  features/, one line here and its routes in index.ts. */
export class Board extends DurableObject<Env> {
  private readonly core: Core;
  private readonly flares: Flares;
  private readonly quests: Hunts;
  /** Only in the memory. */
  private readonly asked = new Map<string, { since: number; worlds: Set<string> }>();

  constructor(ctx: DurableObjectState, env: Env) {
    super(ctx, env);
    this.core = new Core(ctx, env);
    this.flares = this.core.use(new Flares(this.core));
    this.quests = this.core.use(new Hunts(this.core, this.flares));
    ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair("ping", "pong"));
  }

  // What index.ts may call
  list() { return this.flares.list(); }
  add(wish: Wish, ip: string) { return this.flares.add(wish, ip); }
  keep(id: string, key: string, news: { free?: number; stage?: string }) { return this.flares.keep(id, key, news); }
  come(id: string, ip: string) { return this.flares.come(id, ip); }
  end(id: string, key: string) { return this.flares.end(id, key); }
  remove(id: string, hours: number) { return this.flares.remove(id, hours); }
  hunts() { return this.quests.open(); }
  /** For the game, which asks again and again: the answer waits until there is something newer than what it has. */
  board(game: string, server: string, since: number, world: string | null, ip: string) {
    return this.core.answer(async () => {
      return this.boardOf(game, server, since, world && await this.mayAsk(world, ip) ? world : null);
    });
  }
  private async mayAsk(world: string, ip: string) {
    const who = await this.core.who(ip), now = Date.now();
    for (const [other, { since }] of this.asked) if (now - since > TEN_MINUTES) this.asked.delete(other);
    const mine = this.asked.get(who) ?? { since: now, worlds: new Set<string>() };
    if (!mine.worlds.has(world) && mine.worlds.size >= EACH_WORLDS) return false;
    mine.worlds.add(world);
    this.asked.set(who, mine);
    return true;
  }
  private async boardOf(game: string, server: string, since: number, world: string | null) {
    const topics = [game, Hunts.topic(game, server)];
    // 0 of the world that the game has the code of, 1 open ones, 2 of other private worlds, without their code
    const rank = (hunt: Hunt) => { const secret = secretOf(hunt); return secret === null ? 1 : secret === world ? 0 : 2; };
    await this.core.news(topics, since);
    const quests = this.quests.list().filter((hunt) => hunt.game === game), names = new Map(quests.map((hunt) => [hunt.id, hunt.names]));
    return {
      version: this.core.version(topics), hunts: quests.filter((hunt) => hunt.server === server).sort((a, b) => rank(a) - rank(b)).map((hunt) => (rank(hunt) === 2 ? { ...hunt, hall: hunt.hall.replace(/^Z.{5}/, "Z*****") } : hunt)),
      calls: this.flares.list().filter((call) => call.game === game).map((call) => ({ ...call, names: names.get(call.id) ?? [] })), // a call from inside the game has its quest's number
    };
  }
  report(news: ReturnType<typeof readHunt>, ip: string) { return this.quests.report(news, ip); }
  flare(wish: ReturnType<typeof readFlare>, ip: string) { return this.quests.flare(wish, ip); }
  stats() { return numbers(this.core); }

  alarm() { return this.core.alarm(); }

  /** Only live connections come here: GET /v1/live */
  async fetch(request: Request): Promise<Response> {
    const who = await this.core.who(request.headers.get("CF-Connecting-IP") ?? ""), game = new URL(request.url).searchParams.get("game");
    if (this.ctx.getWebSockets(`from ${who}`).length >= EACH_LISTENERS || this.ctx.getWebSockets().length >= MOST_LISTENERS) return new Response("Too many connections", { status: 429 });
    const { 0: theirs, 1: ours } = new WebSocketPair();
    this.ctx.acceptWebSocket(ours, [`from ${who}`, `game ${game ?? "all"}`]);
    ours.send(JSON.stringify(Object.assign({ type: "all", at: Date.now() }, ...this.core.features.map((feature) => feature.all?.(game) ?? {}))));
    return new Response(null, { status: 101, webSocket: theirs });
  }
  /** Listeners only listen. "ping" is answered without waking the list. */
  webSocketMessage(socket: WebSocket) { socket.close(1008, "Only ping"); }
  webSocketClose(socket: WebSocket, code: number) { try { socket.close(code === 1005 || code === 1006 ? 1000 : code); } catch { /* closed already */ } }
}
