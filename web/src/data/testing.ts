// Everything to play through, and what comes next. testing.json has the status, version and date of every test and plan: that is the
// file to change after a test. Their texts are in src/locales/en/testing.json. Then `npm run testing` writes TESTING.md.

import kept from "./testing.json" with { type: "json" };
import words from "#locale/testing.json" with { type: "json" };

export type Status = "open" | "passed" | "failed";
export type Stage = "testing" | "next" | "planned" | "done";

interface Result {
  status: Status;
  /** The version it was tested with, or for an open one: the version it is new in. */
  version?: string;
  date?: string;
  on?: "pc" | "phone" | "both";
}

export interface Test extends Result {
  /** As an address on the page. */
  id: string;
  do: string;
  expect: string;
}

export interface TestGroup {
  id: string;
  name: string;
  needs?: string;
  where: "offline" | "online";
  tests: Test[];
}

export interface Planned {
  id: string;
  name: string;
  about: string;
  status: Stage;
  version?: string;
  date: string;
}

const texts = words.groups as Record<string, { name: string; needs?: string; tests: Record<string, { do: string; expect: string }> }>;
const plans = words.plan as Record<string, { name: string; about: string }>;

export const UPDATED = kept.updated;
export const GROUPS = (kept.groups as { id: string; where: TestGroup["where"]; tests: ({ id: string } & Result)[] }[]).map(({ id, where, tests }): TestGroup => {
  const { name, needs, tests: said } = texts[id];
  return { id, where, name, needs, tests: tests.map((test) => ({ ...test, ...said[test.id], id: `${id}-${test.id}` })) };
});
export const PLAN = (kept.plan as Omit<Planned, "name" | "about">[]).map((plan): Planned => ({ ...plan, ...plans[plan.id] }));

const all = GROUPS.flatMap(({ tests }) => tests);
export const COUNT = { all: all.length, passed: all.filter(({ status }) => status === "passed").length };
