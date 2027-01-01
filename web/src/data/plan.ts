// What comes next. plan.json has the order, the status and the time of every plan, src/locales/en/plan.json the texts. Then `npm run plan` writes docs/ROADMAP.md.

import kept from "./plan.json" with { type: "json" };
import words from "#locale/plan.json" with { type: "json" };
import { fillIn, LOCALE } from "../lib/text.ts";

export type Stage = keyof typeof words.status;

export interface Planned {
  id: string;
  name: string;
  about: string;
  /** What has to be there or known before. */
  first: string;
  status: Stage;
  /** As in "End of January 2027". */
  when: string;
  /** The item that stands for it. */
  icon: string;
}

const SOURCE = "https://github.com/xalaad/MHF1X", NAME = "MHF1X";
type Part = "early" | "middle" | "end";
const when = (month: string, part: Part) => fillIn(words.page[part], { month: new Date(`${month}-01T00:00:00Z`).toLocaleDateString(LOCALE.code, { month: "long", year: "numeric", timeZone: "UTC" }) });

export const PLANNED = kept.updated;
export const PLAN = (kept.plan as { id: keyof typeof words.plan; status: Stage; month: string; part: Part; icon: string }[]).map(({ id, status, month, part, icon }): Planned => {
  const { name, about, first } = words.plan[id];
  return { id, name, about: fillIn(about, { name: NAME }), first, status, when: when(month, part), icon };
});

/** The form for an idea on GitHub, for one of the plans or for something new. */
export const suggest = (plan?: Planned) => `${SOURCE}/issues/new?${new URLSearchParams({ template: "suggestion.yml", ...(plan && { title: fillIn(words.page.issueTitle, { name: plan.name }) }) })}`;
export const SUGGESTIONS = `${SOURCE}/issues?${new URLSearchParams({ q: "is:issue label:enhancement sort:reactions-+1-desc" })}`;
