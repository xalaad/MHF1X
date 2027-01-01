// Many players at once, then a restart: node test/crowd.mjs EMPTY_FOLDER
import { spawn, execSync } from "node:child_process";
const PORT = 27481, AT = `http://127.0.0.1:${PORT}`, folder = process.argv[2], wait = (ms) => new Promise((d) => setTimeout(d, ms));
const root = new URL("..", import.meta.url);
async function start() {
  const p = spawn(process.execPath, ["node_modules/wrangler/bin/wrangler.js", "dev", "--port", PORT, "--ip", "127.0.0.1", "--persist-to", folder, "--show-interactive-dev-session=false"], { cwd: root, stdio: "ignore", env: { ...process.env, WRANGLER_SEND_METRICS: "false" } });
  for (let i = 0; i < 120; i++) { try { if ((await fetch(`${AT}/v1/calls`)).ok) return p; } catch { /* not yet */ } await wait(250); }
  throw new Error("did not start");
}
const stop = (p) => execSync(`taskkill /pid ${p.pid} /t /f`, { stdio: "ignore" });
const ip = (n) => `10.${n >> 16 & 255}.${n >> 8 & 255}.${n & 255}`;
let p = await start();
const LISTENERS = 400, CALLS = 200, seen = new Map(), delays = []; let lost = 0;
const sockets = await Promise.all(Array.from({ length: LISTENERS }, (_, n) => new Promise((done, fail) => {
  const s = new WebSocket(`ws://127.0.0.1:${PORT}/v1/live`, { headers: { "CF-Connecting-IP": ip(n) } }); let count = 0;
  s.onmessage = (m) => { const d = JSON.parse(m.data); if (d.type === "all") done(s); if (d.type === "call") { count++; delays.push(Date.now() - d.call.since); } seen.set(n, count); };
  s.onerror = () => fail(new Error("no connection")); s.onclose = () => lost++;
})));
const made = await Promise.all(Array.from({ length: CALLS }, (_, n) => fetch(`${AT}/v1/calls`, { method: "POST", headers: { "Content-Type": "application/json", "CF-Connecting-IP": ip(100000 + n) }, body: JSON.stringify({ game: "F1", server: "socom.cc", hall: `MHF1X20${n % 10}`, free: 3, name: `H${n}` }) }).then(async (r) => ({ status: r.status, ...(await r.json()) }))));
await wait(1500);
delays.sort((a, b) => a - b);
console.log("calls made", made.filter((m) => m.status === 201).length, "of", CALLS, "| listeners that heard all", [...seen.values()].filter((v) => v === CALLS).length, "of", LISTENERS, "| lost", lost, "| delay middle", delays[delays.length >> 1], "ms, longest", delays.at(-1), "ms");
sockets.forEach((s) => s.close()); stop(p); await wait(800);
p = await start();
const again = (await (await fetch(`${AT}/v1/calls`)).json()).calls, c = made[0];
const keep = await fetch(`${AT}/v1/calls/${c.call.id}`, { method: "PUT", headers: { "Content-Type": "application/json", Authorization: `Bearer ${c.key}` }, body: "{}" });
console.log("after a restart", again.length, "calls are still there, the caller can go on:", keep.status === 200);
stop(p); process.exit(0);
