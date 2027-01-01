/** What every part of the service shares: the database with its numbered steps, senders and their limits, messages to listeners,
 *  the alarm and the daily numbers. It knows nothing about quests or flares: those are the modules in features/. */
import { Refused } from "./rules.ts";

const TEN_MINUTES = 600_000;
const MOST_WAITING = 3000;
const TOGETHER = 100;         // ms: what changes at once is told at once

export const hex = (bytes: ArrayBuffer) => [...new Uint8Array(bytes)].map((b) => b.toString(16).padStart(2, "0")).join("");
export const random = (bytes: number) => hex(crypto.getRandomValues(new Uint8Array(bytes)).buffer);
export const digest = async (text: string) => hex(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text)));

/** An IPv6 user has a whole network of addresses, so the first four parts count. */
export function network(ip: string): string {
  if (!ip.includes(":")) return ip;
  const [head, tail] = ip.split("::"), a = head ? head.split(":") : [], b = tail ? tail.split(":") : [];
  const all = tail === undefined ? a : [...a, ...Array(Math.max(0, 8 - a.length - b.length)).fill("0"), ...b];
  return all.slice(0, 4).map((part) => parseInt(part, 16).toString(16)).join(":");
}

export type Answer<T> = { ok: true; value: T } | { ok: false; status: number; code: string; text: string };

export type Step = string | ((sql: SqlStorage) => void);
/** For databases from before the steps were counted: they may have the column already. */
export const addColumn = (table: string, column: string, type: string): Step => (sql) => {
  if (!sql.exec<{ name: string }>("SELECT name FROM pragma_table_info(?)", table).toArray().some(({ name }) => name === column)) sql.exec(`ALTER TABLE ${table} ADD COLUMN ${column} ${type}`);
};

/** A module of the service. The core runs its steps, wakes it when something of it is over and asks it for what a new listener has to know. */
export interface Feature {
  readonly name: string;
  /** SQL that makes and changes its tables. Each step runs once, in this order: add new ones at the end and never change old ones. */
  readonly steps: readonly Step[];
  /** Ends what is over. */
  expire?(now: number): void;
  /** When the next thing of it is over, or null. */
  next?(): number | null;
  /** Its part of the first message to a listener. */
  all?(game: string | null): object;
  /** The owner has blocked a sender: takes away what is theirs. */
  forget?(who: string): void;
}

export class Core {
  readonly sql: SqlStorage;
  readonly features: Feature[] = [];
  private readonly salt: string;
  /** Who waits for news, and when each thing changed last. Only in the memory: after a sleep everything counts as new. */
  private readonly waiting = new Set<{ topics: string[]; wake: () => void }>();
  private readonly changed = new Map<string, number>();
  private readonly born = Date.now();
  private clock = this.born;

  constructor(readonly ctx: DurableObjectState, readonly env: Env) {
    this.sql = ctx.storage.sql;
    this.sql.exec("CREATE TABLE IF NOT EXISTS steps (feature TEXT PRIMARY KEY, done INTEGER) WITHOUT ROWID");
    this.upgrade("core", [`CREATE TABLE IF NOT EXISTS made (at INTEGER, who TEXT);
      CREATE TABLE IF NOT EXISTS blocked (who TEXT PRIMARY KEY, until INTEGER) WITHOUT ROWID;
      CREATE TABLE IF NOT EXISTS counts (day TEXT, what TEXT, n INTEGER, PRIMARY KEY (day, what)) WITHOUT ROWID;
      CREATE TABLE IF NOT EXISTS salt (salt TEXT)`]);
    const kept = this.sql.exec<{ salt: string }>("SELECT salt FROM salt").toArray()[0];
    this.salt = kept?.salt ?? random(32);
    if (!kept) this.sql.exec("INSERT INTO salt VALUES (?)", this.salt);
  }
  use<T extends Feature>(feature: T): T {
    this.upgrade(feature.name, feature.steps);
    this.features.push(feature);
    return feature;
  }
  private upgrade(name: string, steps: readonly Step[]) {
    const done = this.sql.exec<{ done: number }>("SELECT done FROM steps WHERE feature = ?", name).toArray()[0]?.done ?? 0;
    if (done >= steps.length) return;
    this.ctx.storage.transactionSync(() => {
      for (const step of steps.slice(done)) if (typeof step === "string") this.sql.exec(step); else step(this.sql);
      this.sql.exec("INSERT OR REPLACE INTO steps VALUES (?, ?)", name, steps.length);
    });
  }

  /** How long nobody has to hear from a caller before it is over, in milliseconds */
  silence = () => Number(this.env.SILENCE) * 1000;

  /** Refusals go to the caller as an answer, everything else is an error. */
  async answer<T>(work: () => Promise<T>): Promise<Answer<T>> {
    try { return { ok: true, value: await work() }; } catch (e) {
      if (e instanceof Refused) return { ok: false, status: e.status, code: e.code, text: e.message };
      throw e;
    }
  }

  /** Addresses are never kept, only this mark of one. The salt never leaves the list. */
  who = (ip: string) => digest(`${this.salt} ${network(ip)}`);
  block(who: string, hours: number) {
    this.sql.exec("INSERT OR REPLACE INTO blocked VALUES (?, ?)", who, Date.now() + hours * 3_600_000);
    for (const feature of this.features) feature.forget?.(who);
  }
  checkBlocked(who: string, now: number, text: string) {
    if (this.sql.exec("SELECT 1 FROM blocked WHERE who = ? AND until > ?", who, now).toArray().length) throw new Refused(403, "blocked", text);
  }
  /** One more new thing of this sender: so many are allowed in ten minutes. */
  countNew(who: string, now: number, most: number, text: string) {
    this.sql.exec("DELETE FROM made WHERE at <= ?", now - TEN_MINUTES);
    if (this.sql.exec<{ n: number }>("SELECT count(*) n FROM made WHERE who = ?", who).one().n >= most) throw new Refused(429, "too-often", text);
    this.sql.exec("INSERT INTO made VALUES (?, ?)", now, who);
  }

  /** The numbers of the statistics: over all days, and for each day if wanted. */
  count(what: string, daily = false) {
    for (const day of daily ? ["all", new Date().toISOString().slice(0, 10)] : ["all"]) this.sql.exec("INSERT INTO counts VALUES (?, ?, 1) ON CONFLICT DO UPDATE SET n = n + 1", day, what);
  }

  /** To the games that wait for this topic. */
  touch(topic: string) {
    this.clock = Math.max(this.clock + 1, Date.now());
    this.changed.set(topic, this.clock);
    for (const one of this.waiting) if (one.topics.includes(topic)) one.wake();
  }
  /** To all who listen, and to the games that wait for this topic. */
  tell(message: object, game: string, topic = game) {
    this.touch(topic);
    const text = JSON.stringify(message);
    for (const socket of [...this.ctx.getWebSockets(`game ${game}`), ...this.ctx.getWebSockets("game all")]) try { socket.send(text); } catch { /* it is closing */ }
  }

  version = (topics: string[]) => Math.max(this.born, ...topics.map((topic) => this.changed.get(topic) ?? 0));
  /** Comes back once one of the topics is newer than that version, or after a while without news. */
  async news(topics: string[], version: number) {
    if (this.version(topics) !== version || this.waiting.size >= MOST_WAITING) return;
    const news = await new Promise<boolean>((done) => {
      const one = { topics, wake: () => { clearTimeout(timer); this.waiting.delete(one); done(true); } };
      const timer = setTimeout(() => { this.waiting.delete(one); done(false); }, Number(this.env.WAIT) * 1000);
      this.waiting.add(one);
    });
    if (news) await new Promise((done) => setTimeout(done, TOGETHER));
  }

  async wake(at: number) {
    const set = await this.ctx.storage.getAlarm();
    if (set === null || set > at) await this.ctx.storage.setAlarm(at);
  }
  async alarm() {
    const now = Date.now();
    for (const feature of this.features) feature.expire?.(now);
    this.sql.exec("DELETE FROM made WHERE at <= ?", now - TEN_MINUTES);
    this.sql.exec("DELETE FROM blocked WHERE until <= ?", now);
    const own = this.sql.exec<{ at: number | null }>("SELECT min(at) at FROM (SELECT at + ? at FROM made UNION ALL SELECT until FROM blocked)", TEN_MINUTES + 1).one().at;
    const next = [own, ...this.features.map((feature) => feature.next?.() ?? null)].filter((at) => at !== null);
    if (next.length) await this.wake(Math.min(...next));
  }
}
