// Writes docs/ROADMAP.md from src/data/plan.json and its texts. --check only compares.
import { readFileSync, writeFileSync } from "node:fs";
import { day } from "../src/data/changelog.ts";
import { PLAN, PLANNED, suggest, SUGGESTIONS } from "../src/data/plan.ts";

const { page, status: STATUS } = JSON.parse(readFileSync(new URL("../src/locales/en/plan.json", import.meta.url), "utf8"));
const SITE = "https://mhf1x.vercel.app", SOURCE = "https://github.com/xalaad/MHF1X";
const FILE = new URL("../../docs/ROADMAP.md", import.meta.url);

const text = [
  `# ${page.title}`, "",
  page.about.replace("{name}", "MHF1X"), "",
  `**[${page.suggest}](${suggest()})** · [${page.suggestions}](${SUGGESTIONS}) · [${page.report}](${SOURCE}/issues)`, "",
  `[On the site](${SITE}/roadmap/) · [Testing](TESTING.md) · [Changelog](../CHANGELOG.md)`, "",
  "| When | What |", "|---|---|",
  ...PLAN.map((plan) => `| **${plan.when}**<br>${STATUS[plan.status]} | **${plan.name}**<br>${plan.about}<br><sub>${page.first} ${plan.first}. [${page.say}](${suggest(plan)})</sub> |`), "",
  page.suggestAbout, "",
  `<sub>${page.updated.replace("{date}", day(PLANNED))}. Made from \`web/src/data/plan.json\` and \`web/src/locales/en/plan.json\` with \`npm run plan\` in \`web/\`.</sub>`,
].join("\n") + "\n";

if (process.argv.includes("--check")) {
  if (readFileSync(FILE, "utf8").replaceAll("\r\n", "\n") !== text) throw new Error("ROADMAP.md is not up to date: npm run plan");
} else writeFileSync(FILE, text);
