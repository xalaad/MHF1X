import type { Found } from "../types";
import { all } from "./db";

const MOST = 40;
const KINDS = `CASE kind WHEN 'Monster' THEN 0 WHEN 'Skill' THEN 1 WHEN 'Weapon' THEN 2 WHEN 'Quest' THEN 3 WHEN 'Armor' THEN 4 ELSE 5 END`;

const quoted = (text: string) => `"${text.replaceAll('"', '""')}"`;

/** Finds names in the whole site. All words have to be there; if nothing fits, the names that share most of the letters. */
export function search(text: string, kind: string | null = null): Found[] {
  const words = text.toLowerCase().replace(/[^\p{L}\p{N}+' -]/gu, " ").split(/[\s-]+/).filter(Boolean).slice(0, 6);
  if (!words.length) return [];
  const long = words.filter((word) => word.length > 2);
  const short = words.filter((word) => word.length < 3);
  const first = `CASE WHEN lower(name) = ? THEN 0 WHEN lower(name) LIKE ? THEN 1 WHEN lower(name) LIKE ? THEN 2 ELSE 3 END`;
  const query = text.trim().toLowerCase();
  const order = [query, `${query.replace(/[%_]/g, "")}%`, `%${query.replace(/[%_]/g, "")}%`];
  const starts = short.map(() => "(' ' || lower(name) || ' ' || lower(more)) LIKE ?").join(" AND ");
  const where = [long.length && "search MATCH ?", starts, kind && "kind = ?"].filter(Boolean).join(" AND ");
  const found = all<Found>(`SELECT name, kind, path, note, picture FROM search WHERE ${where} ORDER BY ${first}, ${KINDS}, length(name) LIMIT ${MOST}`,
    ...(long.length ? [long.map(quoted).join(" AND ")] : []), ...short.map((word) => `% ${word}%`), ...(kind ? [kind] : []), ...order);
  return found.length > 2 ? found : [...found, ...nearly(words).filter((other) => (!kind || other.kind === kind) && !found.some((f) => f.path === other.path))];
}

/** How many letters differ between a word and the beginning of another. Two swapped letters count as one. */
function distance(word: string, other: string) {
  let before: number[] = [];
  let last = Array.from({ length: other.length + 1 }, (_, i) => i);
  for (let i = 1; i <= word.length; i++) {
    const row = [i];
    for (let j = 1; j <= other.length; j++) {
      row[j] = Math.min(last[j] + 1, row[j - 1] + 1, last[j - 1] + Number(word[i - 1] !== other[j - 1]));
      if (word[i - 1] === other[j - 2] && word[i - 2] === other[j - 1]) row[j] = Math.min(row[j], before[j - 2] + 1);
    }
    [before, last] = [last, row];
  }
  return Math.min(...last.slice(Math.max(word.length - 1, 0)));
}

/** Names with the same words but for a few letters: about one wrong letter in four. */
function nearly(words: string[]): Found[] {
  const rows = all<Found>(`SELECT name, kind, path, note, picture FROM search ORDER BY ${KINDS}, length(name)`);
  const off = (name: string) => {
    const parts = name.toLowerCase().split(/[\s-]+/);
    let total = 0;
    for (const word of words) {
      const least = Math.min(...parts.map((part) => distance(word, part)));
      if (least > Math.floor((word.length + 1) / 4)) return Infinity;
      total += least;
    }
    return total;
  };
  return rows.map((row) => ({ row, off: off(row.name) })).filter((r) => r.off < Infinity).sort((a, b) => a.off - b.off).slice(0, 12).map((r) => r.row);
}
