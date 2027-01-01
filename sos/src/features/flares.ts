/** Calls for help: fired by hand on the website or in MHX, with a key, or from inside the game, where they follow their quest. */
import { type Core, digest, type Feature, random } from "../core.ts";
import { type Call, type Flare, type Hunt, Refused, type Wish } from "../rules.ts";

const MOST_CALLS = 500;       // open at the same time
const MOST_COMING = 20;
const EACH_CALLS = 3;         // open from one address: friends behind one router
const EACH_NEW = 6;           // new calls from one address within ten minutes
const LAST_MINUTES = 600_000; // of a quest: nobody can enter any more, so nobody is called

type Row = { id: string; key: string; who: string; call: string; until: number; ends: number };

export class Flares implements Feature {
  readonly name = "flares";
  readonly steps = [`CREATE TABLE IF NOT EXISTS calls (id TEXT PRIMARY KEY, key TEXT, who TEXT, call TEXT, until INTEGER, ends INTEGER) WITHOUT ROWID;
    CREATE TABLE IF NOT EXISTS came (id TEXT, who TEXT, PRIMARY KEY (id, who)) WITHOUT ROWID`];
  constructor(private readonly core: Core) {}

  private rows = () => this.core.sql.exec<Row>("SELECT * FROM calls WHERE until > ?", Date.now()).toArray();
  private row = (id: string) => this.core.sql.exec<Row>("SELECT * FROM calls WHERE id = ? AND until > ?", id, Date.now()).toArray()[0];
  list(): Call[] {
    return this.rows().map((row) => JSON.parse(row.call) as Call).sort((a, b) => b.since - a.since);
  }
  all = (game: string | null) => ({ calls: this.list().filter((call) => !game || call.game === game) });
  expire(now: number) {
    for (const row of this.core.sql.exec<Row>("SELECT * FROM calls WHERE until <= ?", now).toArray()) this.drop(row, "silent");
  }
  next = () => this.core.sql.exec<{ at: number | null }>("SELECT min(until) at FROM calls").one().at;
  forget(who: string) {
    for (const row of this.rows()) if (row.who === who) this.drop(row, "removed");
  }
  countNew = (who: string, now: number) => this.core.countNew(who, now, EACH_NEW, "Too many calls. Wait a few minutes.");

  /** The call of a quest: there while somebody wants it and could still come. */
  async light(hunt: Hunt, flare: Flare | null, who: string, until: number) {
    const { id, game, server, hall, quest, stage, hunters, size, ends } = hunt, free = size - hunters, now = Date.now(), row = this.row(id);
    if (!flare || free < 1 || (ends !== null && ends - now < LAST_MINUTES)) {
      if (row) this.drop(row, "ended");
      return;
    }
    const old = row && JSON.parse(row.call) as Call;
    const call: Call = { id, game, server, hall, quest, rank: null, stage, free, counted: true, ...flare, coming: old?.coming ?? 0, since: old?.since ?? now }, text = JSON.stringify(call);
    if (row?.call === text && until - row.until <= this.core.silence() / 9) return;
    // Nobody has a key for it: it follows its quest
    this.core.sql.exec("INSERT OR REPLACE INTO calls VALUES (?, ?, ?, ?, ?, ?)", id, "", who, text, until, until);
    if (!old) this.countCall(call);
    if (row?.call !== text) this.core.tell({ type: "call", call }, game);
    await this.core.wake(until);
  }
  /** Its quest is over. */
  out(id: string) {
    const row = this.row(id);
    if (row) this.drop(row, "ended");
  }
  private countCall({ server, game, quest }: Call) {
    this.core.count("calls", true);
    this.core.count(`server ${server}`);
    if (quest !== null) this.core.count(`quest ${game} ${quest}`);
  }

  add(wish: Wish, ip: string) {
    return this.core.answer(async () => {
      const who = await this.core.who(ip), key = random(16), hashed = await digest(key), now = Date.now();
      // Nothing is awaited from here on, so two calls at once cannot both take the last place
      this.core.checkBlocked(who, now, "You cannot call for help at the moment.");
      const open = this.rows();
      if (open.filter((row) => row.who === who).length >= EACH_CALLS) throw new Refused(429, "too-many-open", "There are already three open calls from your network.");
      if (open.length >= MOST_CALLS) throw new Refused(503, "full", "The list is full. Try again soon.");
      this.countNew(who, now);
      const call: Call = { id: random(8), ...wish, coming: 0, since: now }, ends = now + Number(this.core.env.LONGEST) * 1000, until = Math.min(now + this.core.silence(), ends);
      this.countCall(call);
      this.core.sql.exec("INSERT INTO calls VALUES (?, ?, ?, ?, ?, ?)", call.id, hashed, who, JSON.stringify(call), until, ends);
      await this.core.wake(until);
      this.core.tell({ type: "call", call }, call.game);
      return { call, key, until };
    });
  }

  /** A sign of life, with the free places and the stage if they changed. */
  keep(id: string, key: string, news: { free?: number; stage?: string }) {
    return this.core.answer(async () => {
      const hashed = await digest(key), row = this.mine(id, hashed), now = Date.now(), call = JSON.parse(row.call) as Call;
      const until = Math.min(now + this.core.silence(), row.ends), changed = (news.free ?? call.free) !== call.free || (news.stage ?? call.stage) !== call.stage;
      if (changed) Object.assign(call, news);
      // Each write counts against the free limit, so signs that come too often are not written
      if (changed || until - row.until > this.core.silence() / 9) this.core.sql.exec("UPDATE calls SET call = ?, until = ? WHERE id = ?", JSON.stringify(call), until, id);
      if (changed) this.core.tell({ type: "call", call }, call.game);
      return { call, until };
    });
  }

  /** A hunter is on the way. Each address counts once for a call. */
  come(id: string, ip: string) {
    return this.core.answer(async () => {
      const who = await this.core.who(ip), row = this.row(id);
      if (!row) throw new Refused(404, "gone", "This call is over.");
      const call = JSON.parse(row.call) as Call;
      if (call.coming < MOST_COMING && this.core.sql.exec("INSERT OR IGNORE INTO came VALUES (?, ?)", id, who).rowsWritten) {
        call.coming++;
        this.core.sql.exec("UPDATE calls SET call = ? WHERE id = ?", JSON.stringify(call), id);
        this.core.count("answers", true);
        this.core.tell({ type: "call", call }, call.game);
      }
      return { call };
    });
  }

  end(id: string, key: string) {
    return this.core.answer(async () => {
      const hashed = await digest(key), row = this.mine(id, hashed);
      this.drop(row, "ended");
      return {};
    });
  }

  /** For the owner of the service: takes a call away and, if wanted, keeps its sender out for some hours. */
  remove(id: string, hours: number) {
    return this.core.answer(async () => {
      const row = this.row(id);
      if (!row) throw new Refused(404, "gone", "This call is over.");
      this.drop(row, "removed");
      if (hours) this.core.block(row.who, hours);
      return {};
    });
  }

  /** The wrong key and an unknown call get the same answer. */
  private mine(id: string, hashed: string): Row {
    const row = this.row(id);
    if (!row || row.key !== hashed) throw new Refused(404, "gone", "This call is over.");
    return row;
  }
  private drop(row: Row, why: string) {
    this.core.sql.exec("DELETE FROM calls WHERE id = ?", row.id);
    this.core.sql.exec("DELETE FROM came WHERE id = ?", row.id);
    this.core.tell({ type: "gone", id: row.id, why }, (JSON.parse(row.call) as Call).game);
  }
}
