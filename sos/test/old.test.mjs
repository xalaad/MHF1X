// A database from before there were numbered steps, with a table that lacked a column: the service brings it up to date and keeps what is in it.
import assert from "node:assert/strict";
import { execSync, spawn } from "node:child_process";
import { mkdtempSync, readdirSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { DatabaseSync } from "node:sqlite";
import { test } from "node:test";

const PORT = 27482, AT = `http://127.0.0.1:${PORT}`, wait = (ms) => new Promise((done) => setTimeout(done, ms));
const place = { game: "F1", server: "socom.cc", hall: "MHPSP003", mark: "00aa" };
const put = async (path, body) => (await fetch(AT + path, { method: "PUT", headers: { "Content-Type": "application/json", "CF-Connecting-IP": "203.0.113.9" }, body: JSON.stringify(body) })).status;
const get = async (path) => (await fetch(AT + path)).json();
async function start(folder) {
  const server = spawn(process.execPath, ["node_modules/wrangler/bin/wrangler.js", "dev", "--port", PORT, "--ip", "127.0.0.1", "--persist-to", folder, "--show-interactive-dev-session=false"],
    { cwd: new URL("..", import.meta.url), stdio: "ignore", env: { ...process.env, WRANGLER_SEND_METRICS: "false", WRANGLER_HIDE_BANNER: "true" } });
  for (let i = 0; i < 120; i++) { try { if ((await fetch(`${AT}/v1/calls`)).ok) break; } catch { /* not yet */ } await wait(250); }
  return async () => {
    if (process.platform === "win32") try { execSync(`taskkill /pid ${server.pid} /t /f`, { stdio: "ignore" }); } catch { /* gone */ } else server.kill();
    await wait(700);
  };
}

test("an old database is brought up to date and keeps its quests", async () => {
  const folder = mkdtempSync(join(tmpdir(), "sos-old-"));
  let stop = await start(folder);
  try {
    assert.equal(await put("/v1/hunts", { ...place, by: "0001", quest: 1101, hunters: 1, size: 4, stage: "hall" }), 200);
    await stop();
    let changed = 0;
    for (const file of readdirSync(folder, { recursive: true }).filter((f) => f.endsWith(".sqlite"))) {
      const db = new DatabaseSync(join(folder, file));
      if (db.prepare("SELECT 1 FROM sqlite_master WHERE name = 'posted'").get()) { db.exec("DROP TABLE steps; ALTER TABLE posted DROP COLUMN flare"); changed++; }
      db.close();
    }
    assert.equal(changed, 1);
    stop = await start(folder);
    assert.equal((await get("/v1/hunts")).hunts[0]?.quest, 1101);
    assert.equal(await put("/v1/flares", { ...place, on: true, name: "Aria", mod: null }), 200);
    assert.equal((await get("/v1/calls")).calls[0]?.name, "Aria");
  } finally {
    await stop();
    try { rmSync(folder, { recursive: true, force: true }); } catch { /* still in use */ }
  }
});
