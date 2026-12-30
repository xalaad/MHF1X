// The game's data for builds away from the computer that has the ISO: a private file in the site's Vercel storage.
// `npm run save-game` uploads it. game-data.json names the file that belongs to this commit.
import { spawnSync } from "node:child_process";
import { createHash } from "node:crypto";
import { createReadStream, createWriteStream, readFileSync, rmSync, writeFileSync } from "node:fs";
import { Readable } from "node:stream";
import { pipeline } from "node:stream/promises";
import { get, head, put } from "@vercel/blob";

const NOTE = "game-data.json";
const PACK = "game-data.tar.gz";
const FOLDERS = ["data/mhf1.db", "public/game"];

function tar(...options) {
  const { status } = spawnSync("tar", options, { stdio: "inherit" });
  if (status !== 0) throw new Error("tar failed");
}

async function hashOf(file) {
  const hash = createHash("sha256");
  for await (const part of createReadStream(file)) hash.update(part);
  return hash.digest("hex");
}

/** Gets the data that belongs to this commit. */
export async function fetchGame() {
  const { file, sha256 } = JSON.parse(readFileSync(NOTE, "utf8"));
  const found = await get(file, { access: "private" });
  if (found?.statusCode !== 200) throw new Error(`${file} is not in the storage`);
  await pipeline(Readable.fromWeb(found.stream), createWriteStream(PACK));
  if (await hashOf(PACK) !== sha256) throw new Error(`${file} is damaged`);
  tar("-xzf", PACK);
  rmSync(PACK);
  console.log(`The game's data: ${file}`);
}

async function saveGame() {
  tar("-czf", PACK, ...FOLDERS);
  const sha256 = await hashOf(PACK);
  const file = `game-${sha256.slice(0, 12)}.tar.gz`;
  const there = await head(file).catch(() => null);
  if (!there) await put(file, createReadStream(PACK), { access: "private", multipart: true, contentType: "application/gzip" });
  rmSync(PACK);
  writeFileSync(NOTE, `${JSON.stringify({ file, sha256 }, null, 2)}\n`);
  console.log(`${there ? "Already there" : "Uploaded"}: ${file}. Commit ${NOTE}, and the next push uses it.`);
}

if (process.argv[2] === "save") await saveGame();
