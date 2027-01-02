// Writes CHANGELOG.md from src/data/changelog.ts. --check only compares, --notes prints the newest version for its release on GitHub.
import { readFileSync, writeFileSync } from "node:fs";
import { anchor, CHANGELOG, day, KINDS } from "../src/data/changelog.ts";

const SITE = "https://mhf1x.vercel.app", SOURCE = "https://github.com/xalaad/MHF1X";
const FILE = new URL("../../CHANGELOG.md", import.meta.url);
const { version } = JSON.parse(readFileSync(new URL("../src/data/patch.json", import.meta.url), "utf8"));
if (CHANGELOG[0].version !== version) throw new Error(`The patch is ${version}, but the changelog starts with ${CHANGELOG[0].version}`);

const list = ({ changes }) => KINDS.flatMap(({ kind, name }) => {
  const lines = changes.filter((change) => change.kind === kind);
  return lines.length ? [`**${name}**`, "", ...lines.map(({ text, link }) => `- ${text}${link ? ` [${link.name}](${SITE}${link.href})` : ""}`), ""] : [];
});

const all = [
  "# Changelog", "", `Every version of [MHF1X](${SITE}), newest first. With filters and a search: [${SITE.slice(8)}/changelog](${SITE}/changelog/).`, "",
  `[Patch your game](${SITE}/patcher/) · [Releases](${SOURCE}/releases) · [What comes next](docs/ROADMAP.md) · [Technical notes](docs/SPEC.md) · [Feed](${SITE}/changelog/feed.xml)`, "",
  ...CHANGELOG.flatMap((entry) => [
    `## [${entry.version}](${entry.source ? SOURCE + entry.source : `${SITE}/changelog/#${anchor(entry.version)}`}): ${entry.title}`, "",
    ...(entry.date ? [day(entry.date), ""] : []), ...list(entry),
  ]),
].join("\n").trimEnd() + "\n";

if (process.argv.includes("--notes")) {
  console.log([
    ...list(CHANGELOG[0]),
    "## Get it", "",
    `**[Patch your game in the browser](${SITE}/patcher/)**: choose your own ISO (USA, ULUS-10084, the original or one with MHF1X) and save the new one. Nothing is uploaded.`, "",
    `Or apply \`MHF1X_v${version}.xdelta\` below to that ISO with an xdelta tool. To update, use the original or the game you have: both give the same. Load your save in the game, not a savestate.`, "",
    `**[MHX Connect](${SITE}/mhx/)**, to play together: \`MHX.apk\` for Android 8 or newer, \`MHX.zip\` for Windows 10 and 11.`, "",
    `[All versions](${SITE}/changelog/) · [Features](${SITE}/features/) · [Guide](${SOURCE}/blob/main/docs/GUIDE.md) · [Report a problem](${SOURCE}/issues)`,
  ].join("\n"));
} else if (process.argv.includes("--check")) {
  if (readFileSync(FILE, "utf8").replaceAll("\r\n", "\n") !== all) throw new Error("CHANGELOG.md is not up to date: npm run changelog");
} else writeFileSync(FILE, all);
