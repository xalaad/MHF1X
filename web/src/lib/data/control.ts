import { type ChildProcess, spawn } from "node:child_process";
import { statSync } from "node:fs";
import { join } from "node:path";
import { all, fact, FILE, one } from "./db";

const ROOT = join(process.cwd(), "..");
const ROWS = 50;
const LOG = 4000; // characters

/** The control page is for the owner's computer: while developing, or if CONTROL=1 is set, and only by this address. */
export const allowed = (host: string | null) =>
  (process.env.NODE_ENV === "development" || process.env.CONTROL === "1") && /^(localhost|127\.0\.0\.1|\[::1\])(:\d+)?$/.test(host ?? "");

const tables = () => all<{ name: string }>("SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'search%' ORDER BY name").map((t) => t.name);

export function overview() {
  const { mtime, size } = statSync(FILE);
  return {
    made: mtime.toISOString(), size, checks: fact<string[]>("checks"),
    tables: tables().map((name) => ({ name, rows: one<{ n: number }>(`SELECT count(*) AS n FROM "${name}"`)!.n })),
  };
}

/** One page of a table, with the rows that hold the text anywhere. */
export function browse(table: string, text: string, page: number) {
  if (!tables().includes(table)) return null;
  const columns = all<{ name: string }>("SELECT name FROM pragma_table_info(?)", table).map((c) => c.name);
  const where = text ? `WHERE ${columns.map((c) => `"${c}" LIKE ?1`).join(" OR ")}` : "";
  const values = text ? [`%${text}%`] : [];
  return {
    columns, total: one<{ n: number }>(`SELECT count(*) AS n FROM "${table}" ${where}`, ...values)!.n, size: ROWS,
    rows: all<Record<string, string | number | null>>(`SELECT * FROM "${table}" ${where} LIMIT ${ROWS} OFFSET ${ROWS * page}`, ...values),
  };
}

let work: { process: ChildProcess; log: string; code: number | null; told?: boolean } | undefined;

export const workState = () => (work ? { running: work.code === null, code: work.code, log: work.log } : null);

/** True once after each successful rebuild: the finished pages have to be made again too. */
export function justRebuilt() {
  if (work?.code !== 0 || work.told) return false;
  return (work.told = true);
}

/** Makes the database again from the ISO in the project's folder; with pictures, also all models and pictures. */
export function rebuild(pictures: boolean) {
  if (work?.code === null) return false;
  const process_ = spawn(/* turbopackIgnore: true */ process.env.PYTHON ?? "python", ["scripts/export_web.py", ...(pictures ? [] : ["--data"])], {
    cwd: ROOT, env: { ...process.env, PYTHONUTF8: "1", PYTHONDONTWRITEBYTECODE: "1" }, windowsHide: true,
    shell: process.platform === "win32", // there, python is often a script of pyenv
  });
  const state = { process: process_, log: "", code: null as number | null };
  const note = (text: unknown) => { state.log = (state.log + text).slice(-LOG); };
  process_.stdout.on("data", note);
  process_.stderr.on("data", note);
  process_.on("error", (error) => { note(error.message); state.code = -1; });
  process_.on("close", (code) => { state.code = code ?? -1; });
  work = state;
  return true;
}
