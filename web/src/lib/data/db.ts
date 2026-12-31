// The site's database, made from the game by scripts/export_web.py. Only for the server.
import { statSync } from "node:fs";
import { join } from "node:path";
import { DatabaseSync, type SQLInputValue, type StatementSync } from "node:sqlite";
import game from "#locale/game.json" with { type: "json" };
import { type GameTexts, translate } from "./translate";

export const FILE = join(process.cwd(), "data/mhf1.db");

const WAIT = 5000; // ms, while a new one is being copied in

let open: { db: DatabaseSync; made: number; statements: Map<string, StatementSync> } | undefined;

/** Opened once, and again when the control page has made a new one. */
function database() {
  const made = statSync(FILE).mtimeMs;
  if (open?.made !== made) {
    open?.db.close();
    open = { db: new DatabaseSync(FILE, { readOnly: true, timeout: WAIT }), made, statements: new Map() };
    translate(open.db, game as GameTexts);
  }
  return open;
}

export function all<Row>(sql: string, ...values: SQLInputValue[]): Row[] {
  const { db, statements } = database();
  let statement = statements.get(sql);
  if (!statement) statements.set(sql, (statement = db.prepare(sql)));
  return statement.all(...values).map((row) => ({ ...row })) as Row[];
}

export const one = <Row>(sql: string, ...values: SQLInputValue[]): Row | undefined => all<Row>(sql, ...values)[0];

/** " (2 of 5)" for a thing whose name others have too: the game keeps such twins apart only inside. */
export function twin(table: "items" | "weapons" | "armor", { id, name }: { id: number; name: string }) {
  const ids = all<{ id: number }>(`SELECT id FROM ${table} WHERE name = ? ORDER BY id`, name);
  return ids.length > 1 ? ` (${ids.findIndex((other) => other.id === id) + 1} of ${ids.length})` : "";
}

export const fact = <Value>(name: string): Value =>
  JSON.parse(one<{ value: string }>("SELECT value FROM facts WHERE name = ?", name)!.value) as Value;
