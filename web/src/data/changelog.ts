// What changed in every version. The entries are in src/locales/en/changelog-entries.json, newest first. The changelog page, its feed, CHANGELOG.md and the release notes on
// GitHub are all made from them: after a change run `npm run changelog`. docs/SPEC.md has the technical side.

import entries from "#locale/changelog-entries.json" with { type: "json" };
import words from "#locale/changelog.json" with { type: "json" };
import { LOCALE } from "../lib/text.ts";

export type Kind = "new" | "better" | "fixed";

export interface Change {
  kind: Kind;
  text: string;
  /** Where to see it on this site. In features, the part behind # is the feature's title. */
  link?: { href: string; name: string };
}

export interface Version {
  version: string;
  /** Missing for the first versions: nobody wrote it down. */
  date?: string;
  title: string;
  /** Its page on GitHub, under the project's address. Versions before 1.20.0 were never published there. */
  source?: string;
  changes: Change[];
}

export const CHANGELOG = entries as Version[];

export const KINDS: { kind: Kind; name: string }[] = [
  { kind: "new", name: words.kinds.new }, { kind: "better", name: words.kinds.better }, { kind: "fixed", name: words.kinds.fixed },
];

export const anchor = (version: string) => `v${version.replaceAll(".", "-")}`;
export const day = (date: string) => new Date(`${date}T00:00:00Z`).toLocaleDateString(LOCALE.code, { day: "numeric", month: "long", year: "numeric", timeZone: "UTC" });
