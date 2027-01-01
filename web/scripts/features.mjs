// Writes docs/FEATURES.md and the part of README.md between its two marks, from the same texts and pictures as the site. --check only compares.
import { readFileSync, writeFileSync } from "node:fs";
import { FEATURES, TOP } from "../src/data/features.ts";

const SITE = "https://mhf1x.vercel.app";
const json = (file) => JSON.parse(readFileSync(new URL(file, import.meta.url), "utf8"));
const { highlights: { slides }, view: { option: OPTION } } = json("../src/locales/en/features.json");
const { version } = json("../src/data/patch.json");
const count = FEATURES.reduce((sum, { features }) => sum + features.length, 0);
const anchor = (name) => name.toLowerCase().replaceAll(" ", "-");
const attribute = (text) => text.replaceAll("&", "&amp;").replaceAll('"', "&quot;");
const shots = ({ art }, folder) => ("shots" in art ? art.shots.map((file) => `${folder}web/public/screens/${file}`) : []);

const row = (feature) => {
  const { id, title, text, details, option, href, link, art } = feature, pictures = shots(feature, "../");
  const width = art.kind === "phone" ? Math.floor(320 / pictures.length) - 4 : 320;
  return [
    "<tr>",
    ...(pictures.length ? [`<td width="340">${pictures.map((file) => `<img src="${file}" width="${width}" alt="${attribute(title)}">`).join(" ")}</td>`] : []),
    `<td${pictures.length ? "" : ' colspan="2"'}><a id="${id}"></a><b>${title}</b><br>${text}`,
    `<ul>${details.map((line) => `<li>${line}</li>`).join("")}</ul>`,
    ...(option ? [`<sub>${OPTION.replaceAll("strong>", "b>").replace("{option}", option)}</sub>`] : []),
    ...(href ? [`<sub><a href="${SITE}${href}">${link}</a></sub>`] : []),
    "</td>", "</tr>",
  ];
};

const all = [
  "# Features", "",
  `All ${count} features of MHF1X ${version} and of MHX, its app for Android and Windows, as [on the site](${SITE}/features/). How to use them is in [the guide](GUIDE.md).`, "",
  FEATURES.map(({ name, features }) => `[${name}](#${anchor(name)}) ${features.length}`).join(" · "), "",
  ...FEATURES.flatMap(({ name, features }) => [`## ${name}`, "", "<table>", ...features.flatMap(row), "</table>", ""]),
  "<sub>Made from `web/src/data/features.ts` and `web/src/locales/en/features.json` with `npm run features` in `web/`.</sub>",
].join("\n") + "\n";

const best = TOP.slice(1).map((feature) => ({ ...slides[feature.id], id: feature.id, picture: shots(feature, "")[0] }));
const pairs = best.flatMap((_, i) => (i % 2 ? [] : [best.slice(i, i + 2)]));
const short = [
  "| | |", "|---|---|",
  ...pairs.flatMap((pair) => [
    `| ${pair.map(({ picture, title }) => `<img src="${picture}" width="430" alt="${title}">`).join(" | ")} |`,
    `| ${pair.map(({ title, text, id }) => `**[${title}](docs/FEATURES.md#${id})**<br>${text}`).join(" | ")} |`,
  ]), "",
  `**And much more in your game**: [all ${count} features](docs/FEATURES.md) with pictures.`, "",
  "| | |", "|---|---|",
  ...FEATURES.filter(({ id }) => id !== "sos").map(({ name, features }) => `| [**${name}**](docs/FEATURES.md#${anchor(name)}) | ${features.filter((feature) => !TOP.includes(feature)).map(({ title }) => title).join(" · ")} |`),
].join("\n");

const README = new URL("../../README.md", import.meta.url), MARKS = /(<!-- features, by npm run features -->\n)[^]*?(\n<!-- end -->)/;
const before = readFileSync(README, "utf8").replaceAll("\r\n", "\n");
if (!MARKS.test(before)) throw new Error("README.md has lost the marks for the features");
const readme = before.replace(MARKS, (_, start, end) => start + short + end).replace(/badge\/version-[\d.]+-/, `badge/version-${version}-`);

for (const [file, text] of [[new URL("../../docs/FEATURES.md", import.meta.url), all], [README, readme]]) {
  if (!process.argv.includes("--check")) writeFileSync(file, text);
  else if (readFileSync(file, "utf8").replaceAll("\r\n", "\n") !== text) throw new Error(`${file.pathname.split("/").pop()} is not up to date: npm run features`);
}
