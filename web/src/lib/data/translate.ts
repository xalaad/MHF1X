// The names and texts of the game are in the database, in English. A language can have others in its game.json:
// what is not in there keeps the one of the database.
import type { DatabaseSync } from "node:sqlite";

/** The columns of each table that people read, and what tells its rows apart in game.json. */
export const READ: Record<string, { key: string; columns: string[] }> = {
  items: { key: "slug", columns: ["name", "text"] },
  monsters: { key: "slug", columns: ["name"] },
  quests: { key: "slug", columns: ["title", "name", "goal", "failure", "client", "text"] },
  weapons: { key: "slug", columns: ["name", "text"] },
  armor: { key: "slug", columns: ["name", "text"] },
  armor_sets: { key: "slug", columns: ["name"] },
  trees: { key: "slug", columns: ["name"] },
  skills: { key: "tree || ' ' || points", columns: ["name"] },
};

export type GameTexts = Record<string, Record<string, Record<string, string>>>;

/** Lays the texts of a language over the tables. A view of this connection has the table's own name, so no query has to know of it. */
export function translate(db: DatabaseSync, texts: GameTexts) {
  for (const [table, rows] of Object.entries(texts)) {
    const { key, columns } = READ[table];
    db.exec(`CREATE TEMP TABLE words_${table} (word_key TEXT PRIMARY KEY, ${columns.map((c) => `new_${c} TEXT`).join(", ")})`);
    const add = db.prepare(`INSERT INTO words_${table} VALUES (?${", ?".repeat(columns.length)})`);
    for (const [row, words] of Object.entries(rows)) add.run(row, ...columns.map((c) => words[c] ?? null));
    const all = (db.prepare(`PRAGMA main.table_info(${table})`).all() as { name: string }[]).map(({ name }) => (columns.includes(name) ? `coalesce(new_${name}, ${name}) AS ${name}` : name));
    db.exec(`CREATE TEMP VIEW ${table} AS SELECT ${all.join(", ")} FROM main.${table} LEFT JOIN words_${table} ON word_key = ${key}`);
  }
}
