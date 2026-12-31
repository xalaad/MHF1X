// The languages of the site. `npm run locale -- fr` makes src/locales/fr from the English one, with the names and texts of the
// game's database in its game.json, all still in English. Run again, it adds what is new and names what doesn't fit.
import { existsSync, mkdirSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { DatabaseSync } from "node:sqlite";
import { READ } from "../src/lib/data/translate.ts";

const code = process.argv[2];
if (!/^[a-z]{2}(-[A-Z]{2})?$/.test(code ?? "") || code === "en") throw new Error("Which language? For example: npm run locale -- fr");
const folder = new URL(`../src/locales/${code}/`, import.meta.url), english = new URL("../src/locales/en/", import.meta.url);
const read = (file) => JSON.parse(readFileSync(file, "utf8"));
const places = (text) => JSON.stringify((text.match(/\{\w+\}|<\/?\w+>/g) ?? []).sort());
const problems = [];
let added = 0;

/** The texts of the language, and the English ones where it has none yet. */
function together(from, to, at) {
  if (typeof from === "string") {
    if (to === undefined) { added++; return from; }
    if (typeof to !== "string" || places(from) !== places(to)) problems.push(`${at}: other {places} or <marks> than in English`);
    return to;
  }
  if (from === null || typeof from !== "object") return to ?? from;
  if (Array.isArray(from)) return from.map((value, i) => together(value, to?.[i], `${at} ${i}`));
  const forms = "other" in from; // a language can have more or fewer forms for numbers
  for (const key of Object.keys(to ?? {})) if (!(key in from) && !forms) problems.push(`${at} ${key}: not in English any more`);
  if (forms && to) return to;
  return Object.fromEntries(Object.entries(from).map(([key, value]) => [key, together(value, to?.[key], `${at} ${key}`)]));
}

function game() {
  const db = new DatabaseSync(new URL("../data/mhf1.db", import.meta.url), { readOnly: true });
  return Object.fromEntries(Object.entries(READ).map(([table, { key, columns }]) => [table, Object.fromEntries(
    db.prepare(`SELECT ${key} AS key, ${columns.join(", ")} FROM ${table}`).all().map(({ key, ...words }) => [key, Object.fromEntries(Object.entries(words).filter(([, text]) => text))]))]));
}

mkdirSync(folder, { recursive: true });
for (const file of readdirSync(english)) {
  const to = new URL(file, folder);
  const from = file === "game.json" ? game() : read(new URL(file, english));
  if (file === "locale.json" && !existsSync(to)) Object.assign(from, { code, name: new Intl.DisplayNames(code, { type: "language" }).of(code), numbers: code, dir: ["ar", "fa", "he", "ur"].includes(code.slice(0, 2)) ? "rtl" : "ltr" });
  writeFileSync(to, JSON.stringify(together(from, existsSync(to) ? read(to) : undefined, file), null, 2) + "\n");
}
console.log(`src/locales/${code}: ${added} texts are new, in English. ${problems.length ? `These don't fit:\n${problems.join("\n")}` : "The rest fits."}`);
