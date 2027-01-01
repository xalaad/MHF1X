// Writes docs/TESTING.md from src/data/testing.json and its texts. --check only compares.
import { readFileSync, writeFileSync } from "node:fs";
import { day } from "../src/data/changelog.ts";
import { COUNT, GROUPS, PLAN, UPDATED } from "../src/data/testing.ts";

const { status: STATUS, on: ON } = JSON.parse(readFileSync(new URL("../src/locales/en/testing.json", import.meta.url), "utf8"));
const SITE = "https://mhf1x.vercel.app", SOURCE = "https://github.com/xalaad/MHF1X";
const FILE = new URL("../../docs/TESTING.md", import.meta.url);
const SIGN = { passed: "x", open: " ", failed: " " };
const count = (tests) => `${tests.filter(({ status }) => status === "passed").length} of ${tests.length}`;
const result = ({ status, version, date, on }) => `${STATUS[status]}${version ? `${status === "open" ? ", new in " : " with "}${version}` : ""}${on ? ` (${ON[on]})` : ""}${date && status !== "open" ? `, ${day(date)}` : ""}`;
const part = (where) => GROUPS.filter((group) => group.where === where).flatMap(({ id, name, needs, tests }) => [
  `### ${name}`, "", `${count(tests)} passed.${needs ? ` ${needs}` : ""}`, "",
  ...tests.flatMap((test, n) => [`- [${SIGN[test.status]}] **${n + 1}. ${test.do}**${test.status === "failed" ? " ❌" : ""}<br>`, `  ${test.expect}<br>`, `  <sub>${result(test)} · [\`${test.id}\`](${SITE}/testing/#${id})</sub>`]), "",
]);

const text = [
  "# Testing", "",
  `Everything MHF1X does, from patching the game to hunting together: **${COUNT.passed} of ${COUNT.all}** tests passed. Last change on ${day(UPDATED)}.`, "",
  `[As a page to tick off](${SITE}/testing/) · [Something does not work](${SOURCE}/issues) · [Patch your game](${SITE}/patcher/) · [Changelog](../CHANGELOG.md)`, "",
  "| | Passed | |", "|---|---|---|",
  ...GROUPS.map(({ name, where, tests }) => `| [${name}](#${name.toLowerCase().replace(/[^a-z0-9 -]/g, "").replaceAll(" ", "-")}) | ${count(tests)} | ${where === "online" ? "Online" : "Offline"} |`), "",
  "## Offline", "", ...part("offline"), "## Online", "", ...part("online"),
  "## What comes next", "", "| | Status | Since |", "|---|---|---|",
  ...PLAN.map(({ name, about, status, version, date }) => `| **${name}**<br>${about} | ${STATUS[status]}${version ? `, ${version}` : ""} | ${day(date)} |`), "",
  "<sub>Made from `web/src/data/testing.json` (status, version and date) and `web/src/locales/en/testing.json` (texts) with `npm run testing` in `web/`.</sub>",
].join("\n") + "\n";

if (process.argv.includes("--check")) {
  if (readFileSync(FILE, "utf8").replaceAll("\r\n", "\n") !== text) throw new Error("TESTING.md is not up to date: npm run testing");
} else writeFileSync(FILE, text);
