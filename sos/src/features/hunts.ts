/** The quests of all halls, as the games report them, and the flares that their hunters fire from inside. */
import { addColumn, type Core, type Feature, random } from "../core.ts";
import { type Flare, type Hunt, isHidden, type readFlare, type readHunt, Refused, secretOf } from "../rules.ts";
import type { Flares } from "./flares.ts";

const EACH_HUNTS = 4;         // quests reported from one address
const MOST_HUNTS = 500;
const CLOCK_SLACK = 20_000;   // ms

export class Hunts implements Feature {
  readonly name = "hunts";
  readonly steps = [
    "CREATE TABLE IF NOT EXISTS posted (place TEXT PRIMARY KEY, who TEXT, by TEXT, before TEXT, taken INTEGER, hunt TEXT, until INTEGER) WITHOUT ROWID",
    addColumn("posted", "flare", "TEXT"),
  ];
  /** Quests whose game is heard often end soon after its last word. Kept in the memory, so not every word is written. After a sleep the longer time in the table counts. */
  private readonly alive = new Map<string, ReturnType<typeof setTimeout>>();
  constructor(private readonly core: Core, private readonly flares: Flares) {}

  /** The quests of all halls, posted or running. */
  list(): Hunt[] {
    return this.core.sql.exec<{ hunt: string }>("SELECT hunt FROM posted WHERE until > ? ORDER BY place", Date.now()).toArray().map(({ hunt }) => JSON.parse(hunt) as Hunt);
  }
  /** Without those of private worlds and those with a password. */
  open = () => this.list().filter((hunt) => !isHidden(hunt));
  all = (game: string | null) => ({ hunts: this.open().filter((hunt) => !game || hunt.game === game) });
  /** Who has to hear of its news. */
  static topic(game: string, server: string) { return `${game} ${server}`; }
  private tell(message: object, hunt: Hunt) {
    const topic = Hunts.topic(hunt.game, hunt.server);
    if (isHidden(hunt)) this.core.touch(topic); else this.core.tell(message, hunt.game, topic);
  }
  expire(now: number) {
    for (const { place, hunt } of this.core.sql.exec<{ place: string; hunt: string }>("SELECT place, hunt FROM posted WHERE until <= ?", now).toArray()) this.endHunt(place, JSON.parse(hunt) as Hunt);
  }
  next = () => this.core.sql.exec<{ at: number | null }>("SELECT min(until) at FROM posted").one().at;
  forget(who: string) {
    for (const { place, hunt } of this.core.sql.exec<{ place: string; hunt: string }>("SELECT place, hunt FROM posted WHERE who = ?", who).toArray()) this.endHunt(place, JSON.parse(hunt) as Hunt);
  }

  /** Where that quest is kept. Who posted one can leave it and post another while the others hunt on: both have its mark, so the second
   * one is kept by who reports it. One waits and one runs, else it is the same quest with a new leader. */
  private placeOf({ game, server, hall, mark }: ReturnType<typeof readHunt>["place"], by: string | null, stage: string | null) {
    const place = `${game} ${server} ${hall} ${mark}`, own = `${place} ${by}`, now = Date.now();
    const at = (where: string) => this.core.sql.exec<{ hunt: string; by: string }>("SELECT hunt, by FROM posted WHERE place = ? AND until > ?", where, now).toArray()[0];
    if (by === null) return place;
    const row = at(place);
    return at(own) || (stage && row && row.by !== by && (JSON.parse(row.hunt) as Hunt).stage !== stage) ? own : place;
  }

  /** What a game says about its own quest. When its first hunter leaves, the game of the next one goes on with the same mark. */
  report({ place: at, by, news }: ReturnType<typeof readHunt>, ip: string) {
    return this.core.answer(async () => {
      const who = await this.core.who(ip), now = Date.now(), place = this.placeOf(at, by, news?.hunt.stage ?? null), until = now + this.core.silence();
      this.core.checkBlocked(who, now, "You cannot do that at the moment.");
      const row = this.core.sql.exec<{ hunt: string; by: string; before: string | null; taken: number; until: number; flare: string | null }>("SELECT hunt, by, before, taken, until, flare FROM posted WHERE place = ? AND until > ?", place, now).toArray()[0];
      let old = row && JSON.parse(row.hunt) as Hunt;
      if (!news) {
        // Who left before the others does not end it for them
        if (old && row.by === by) this.endHunt(place, old);
        return { until: now };
      }
      // Who is on the way out still thinks it leads, for some seconds
      if (row && row.before === by && now - row.taken < 60_000) return { until: row.until };
      // The same hunter has posted a new one, with a password this time or without: whoever saw the old one hears that it is over
      if (old && (old.locked ?? false) !== news.hunt.locked) { this.endHunt(place, old); old = undefined!; }
      // The way of a message takes a moment, so the end moves a little each time: that is no news
      if (old?.ends && news.hunt.ends && Math.abs(old.ends - news.hunt.ends) < CLOCK_SLACK) news.hunt.ends = old.ends;
      const hunt: Hunt = { id: old?.id ?? random(8), ...news.hunt, since: old?.since ?? now }, text = JSON.stringify(hunt);
      this.heard(place, news.keep);
      const flare = old && row?.flare ? JSON.parse(row.flare) as Flare : null;
      if (flare) await this.flares.light(hunt, flare, who, until);
      // As in keep: nothing new and not long ago, so nothing is written
      if (row?.hunt === text && row.by === by && until - row.until <= this.core.silence() / 3) return { until: row.until };
      if (!old && this.core.sql.exec<{ n: number }>("SELECT count(*) n FROM posted WHERE who = ? AND until > ?", who, now).one().n >= EACH_HUNTS) throw new Refused(429, "too-many-open", "There are already four quests from your network.");
      if (!old && this.core.sql.exec<{ n: number }>("SELECT count(*) n FROM posted WHERE until > ?", now).one().n >= MOST_HUNTS) throw new Refused(503, "full", "The list is full. Try again soon.");
      this.core.sql.exec("INSERT OR REPLACE INTO posted VALUES (?, ?, ?, ?, ?, ?, ?, ?)", place, who, by, ...(row && row.by !== by ? [row.by, now] : [row?.before ?? null, row?.taken ?? 0]), text, until, flare && JSON.stringify(flare));
      if (row?.hunt !== text) this.tell({ type: "hunt", hunt }, hunt);
      await this.core.wake(until);
      return { until };
    });
  }
  private heard(place: string, keep: number | null) {
    clearTimeout(this.alive.get(place) ?? null);
    this.alive.delete(place);
    if (keep === null || keep * 1000 >= this.core.silence()) return;
    this.alive.set(place, setTimeout(() => {
      this.alive.delete(place);
      const row = this.core.sql.exec<{ hunt: string }>("SELECT hunt FROM posted WHERE place = ?", place).toArray()[0];
      if (row) this.endHunt(place, JSON.parse(row.hunt) as Hunt);
    }, keep * 1000));
  }
  private endHunt(place: string, hunt: Hunt) {
    clearTimeout(this.alive.get(place) ?? null);
    this.alive.delete(place);
    this.core.sql.exec("DELETE FROM posted WHERE place = ?", place);
    this.flares.out(hunt.id);
    this.tell({ type: "hunt-over", id: hunt.id }, hunt);
  }
  /** Any hunter of a quest that is on the list can call for help from inside the game, and end that call. */
  flare({ place: at, by, flare }: ReturnType<typeof readFlare>, ip: string) {
    return this.core.answer(async () => {
      const who = await this.core.who(ip), now = Date.now(), place = this.placeOf(at, by, null);
      this.core.checkBlocked(who, now, "You cannot call for help at the moment.");
      const row = this.core.sql.exec<{ hunt: string; until: number; flare: string | null }>("SELECT hunt, until, flare FROM posted WHERE place = ? AND until > ?", place, now).toArray()[0];
      if (!row) throw new Refused(404, "gone", "This quest is not on the list.");
      const hunt = JSON.parse(row.hunt) as Hunt;
      if (isHidden(hunt)) throw new Refused(409, "locked", "A quest with a password cannot call everybody.");
      if (flare && !row.flare) this.flares.countNew(who, now);
      this.core.sql.exec("UPDATE posted SET flare = ? WHERE place = ?", flare && JSON.stringify(flare), place);
      await this.flares.light(hunt, flare, who, row.until);
      return {};
    });
  }
}
