// Runs the real service on this computer (wrangler dev), with short times. Nothing goes online.
import assert from "node:assert/strict";
import { spawn, execSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { after, before, test } from "node:test";

const PORT = 27481, AT = `http://127.0.0.1:${PORT}`, ADMIN = "only-for-this-test";
const root = new URL("..", import.meta.url), wait = (ms) => new Promise((done) => setTimeout(done, ms));
let server, folder, log = "";

before(async () => {
  folder = mkdtempSync(join(tmpdir(), "sos-"));
  server = spawn(process.execPath, ["node_modules/wrangler/bin/wrangler.js", "dev", "--port", PORT, "--ip", "127.0.0.1", "--persist-to", folder, "--show-interactive-dev-session=false",
    "--var", "SILENCE:4", "--var", "LONGEST:9", "--var", "WAIT:2", "--var", `ADMIN_KEY:${ADMIN}`], { cwd: root, env: { ...process.env, WRANGLER_SEND_METRICS: "false", WRANGLER_HIDE_BANNER: "true" } });
  for (const out of [server.stdout, server.stderr]) out.on("data", (d) => { log += d; });
  for (let i = 0; i < 120; i++) { try { if ((await fetch(`${AT}/v1/calls`)).ok) return; } catch { /* not yet */ } await wait(250); }
  throw new Error(`The service did not start:\n${log}`);
});
after(async () => {
  if (process.platform === "win32") try { execSync(`taskkill /pid ${server.pid} /t /f`, { stdio: "ignore" }); } catch { /* gone */ } else server.kill();
  await wait(500);
  try { rmSync(folder, { recursive: true, force: true }); } catch { /* still in use */ }
});

let last = 0;
const address = () => `203.0.113.${++last}`;
const good = { game: "F1", server: "socom.cc", hall: "MHPSP003", quest: 1001, rank: "low", free: 3, name: "Aria", mod: "1.24.0" };
async function ask(method, path, { body, key, ip = address(), raw } = {}) {
  const r = await fetch(AT + path, { method, headers: { "CF-Connecting-IP": ip, ...(body || raw ? { "Content-Type": "application/json" } : {}), ...(key ? { Authorization: `Bearer ${key}` } : {}) }, body: raw ?? (body && JSON.stringify(body)) });
  return { status: r.status, text: await r.clone().text(), ...(await r.json().catch(() => ({}))) };
}
const call = (more = {}, ip) => ask("POST", "/v1/calls", { body: { ...good, ...more }, ip });
async function listen(path = "/v1/live") {
  const heard = [], socket = new WebSocket(AT.replace("http", "ws") + path);
  socket.onmessage = (m) => heard.push(m.data === "pong" ? "pong" : JSON.parse(m.data));
  await new Promise((done, fail) => { socket.onopen = done; socket.onerror = fail; });
  const until = async (is) => { for (let i = 0; i < 100; i++) { const m = heard.find(is); if (m) return m; await wait(100); } throw new Error(`not heard: ${JSON.stringify(heard)}`); };
  return { heard, socket, until };
}

test("a call reaches listeners and the list, and its caller can end it", async () => {
  const l = await listen(); await l.until((m) => m.type === "all");
  const c = await call(); assert.equal(c.status, 201, c.text); assert.match(c.key, /^[0-9a-f]{32}$/);
  assert.deepEqual((await l.until((m) => m.call?.id === c.call.id)).call, c.call);
  const list = await ask("GET", "/v1/calls?game=F1"); assert.ok(list.calls.some((x) => x.id === c.call.id));
  const full = await ask("PUT", `/v1/calls/${c.call.id}`, { key: c.key, body: { free: 1 } }); assert.equal(full.call.free, 1);
  await l.until((m) => m.call?.id === c.call.id && m.call.free === 1);
  assert.equal((await ask("DELETE", `/v1/calls/${c.call.id}`, { key: c.key })).status, 200);
  assert.equal((await l.until((m) => m.type === "gone" && m.id === c.call.id)).why, "ended");
  assert.ok(!(await ask("GET", "/v1/calls")).calls.some((x) => x.id === c.call.id));
  l.socket.close();
});

test("no address, key or mark of a sender is ever given out", async () => {
  const ip = "198.51.100.77", l = await listen(), c = await call({}, ip);
  await l.until((m) => m.call?.id === c.call.id);
  const all = JSON.stringify(l.heard) + (await ask("GET", "/v1/calls")).text;
  for (const secret of [ip, c.key, "who", "until"]) assert.ok(!all.includes(secret), secret);
  assert.deepEqual(Object.keys(c.call).sort(), ["coming", "counted", "free", "game", "hall", "id", "mod", "name", "quest", "rank", "server", "since", "stage"]);
  assert.ok(!log.includes(ip)); l.socket.close();
});

test("wrong, private and unknown things are refused", async () => {
  for (const [more, code] of [[{ hall: "ZABCDE01" }, "wrong-hall"], [{ hall: "MHPSP0030" }, "wrong-hall"], [{ hall: null }, "wrong-hall"], [{ server: "192.168.1.13" }, "wrong-server"], [{ server: "evil.example.com" }, "wrong-server"],
    [{ quest: 10001 }, "wrong-quest"], [{ quest: "1001" }, "wrong-quest"], [{ free: 4 }, "wrong-free"], [{ free: 0 }, "wrong-free"], [{ game: "F2" }, "wrong-game"], [{ game: "constructor" }, "wrong-game"], [{ stage: "x" }, "wrong-stage"], [{ rank: "x" }, "wrong-rank"], [{ mod: "<b>" }, "wrong-mod"]]) {
    const r = await call(more); assert.equal(r.status, 400, JSON.stringify(more)); assert.equal(r.error, code);
  }
  assert.equal((await ask("POST", "/v1/calls", { raw: "{nope" })).status, 400);
  assert.equal((await ask("POST", "/v1/calls", { raw: "[]" })).status, 400);
  assert.equal((await ask("POST", "/v1/calls", { raw: JSON.stringify({ ...good, name: "x".repeat(2000) }) })).status, 413);
  assert.equal((await fetch(`${AT}/v1/calls`, { method: "POST", body: JSON.stringify(good) })).status, 415);
  assert.equal((await ask("GET", "/nothing")).status, 404);
  assert.equal((await ask("GET", "/v1/live")).status, 426);
});

test("names carry no links or tricks, and unknown fields are dropped", async () => {
  const c = await call({ name: "  http://a.b/<x>\u202E Hunter of the North ", extra: "hello" });
  assert.equal(c.status, 201, c.text); assert.ok(!/[:/.<>\u202E]/.test(c.call.name)); assert.ok([...c.call.name].length <= 16); assert.ok(!("extra" in c.call));
  assert.equal((await call({ name: "../.." })).call.name, "Hunter");
  assert.equal((await call({ name: "علاء" })).call.name, "علاء");
});

test("only the caller can change or end a call", async () => {
  const c = await call();
  for (const key of [undefined, "0".repeat(32)]) {
    assert.equal((await ask("PUT", `/v1/calls/${c.call.id}`, { key, body: { free: 1 } })).status, 404);
    assert.equal((await ask("DELETE", `/v1/calls/${c.call.id}`, { key })).status, 404);
  }
});

test("silent calls end by themselves, kept ones live on, but not for ever", async () => {
  const l = await listen(), silent = await call(), kept = await call(), start = Date.now();
  const beat = setInterval(() => ask("PUT", `/v1/calls/${kept.call.id}`, { key: kept.key, body: {} }), 1000);
  const gone = await l.until((m) => m.id === silent.call.id); assert.equal(gone.why, "silent");
  assert.ok((await ask("GET", "/v1/calls")).calls.some((x) => x.id === kept.call.id), "kept");
  await l.until((m) => m.id === kept.call.id); clearInterval(beat);
  assert.ok(Date.now() - start > 8000 && Date.now() - start < 12000, `${Date.now() - start}`); l.socket.close();
});

test("one address cannot fill the list, even all at once", async () => {
  const ip = address(), first = await Promise.all(Array.from({ length: 8 }, () => call({}, ip)));
  assert.equal(first.filter((r) => r.status === 201).length, 3);
  for (let i = 0; i < 3; i++) { const c = first.filter((r) => r.status === 201)[i]; await ask("DELETE", `/v1/calls/${c.call.id}`, { key: c.key, ip }); }
  for (let i = 0; i < 3; i++) { const c = await call({}, ip); assert.equal(c.status, 201); await ask("DELETE", `/v1/calls/${c.call.id}`, { key: c.key, ip }); }
  assert.equal((await call({}, ip)).error, "too-often");
  const v6 = await Promise.all([1, 2, 3, 4, 5].map((n) => call({}, `2001:db8:1:2::${n}`)));
  assert.equal(v6.filter((r) => r.status === 201).length, 3, "one IPv6 network counts as one");
});

test("the owner removes a call and blocks its sender, others cannot", async () => {
  const ip = address(), c = await call({}, ip), l = await listen();
  assert.equal((await ask("DELETE", `/v1/calls/${c.call.id}?block=24`, { key: "guess" })).status, 404);
  assert.equal((await ask("DELETE", `/v1/calls/${c.call.id}?block=24`, { key: ADMIN })).status, 200);
  assert.equal((await l.until((m) => m.id === c.call.id)).why, "removed");
  assert.equal((await call({}, ip)).error, "blocked"); assert.equal((await call()).status, 201); l.socket.close();
});

test("hunters on the way are counted once each, and the stage changes", async () => {
  const l = await listen(), c = await call(), ip = address(), path = `/v1/calls/${c.call.id}/coming`; assert.equal(c.call.stage, "hall");
  await Promise.all([1, 2, 3].map(() => ask("POST", path, { ip }))); assert.equal((await ask("POST", path)).call.coming, 2);
  await l.until((m) => m.call?.id === c.call.id && m.call.coming === 2);
  const r = await ask("PUT", `/v1/calls/${c.call.id}`, { key: c.key, body: { stage: "quest" } }); assert.equal(r.call.stage, "quest"); assert.equal(r.call.coming, 2);
  assert.equal((await ask("POST", "/v1/calls/0000000000000000/coming")).status, 404); l.socket.close();
});

test("of ended calls only numbers stay", async () => {
  const s = await ask("GET", "/v1/stats"); assert.ok(s.calls > 5 && s.answers >= 2, s.text); assert.equal(s.quests[0].quest, 1001); assert.equal(s.servers[0].server, "socom.cc"); assert.equal(s.days[0].calls, s.calls);
  assert.ok(!/Aria|MHPSP|203\.0|key|who/.test(s.text), s.text);
});

test("listeners only listen, and ping is answered", async () => {
  const a = await listen("/v1/live?game=F1"); a.socket.send("ping"); await a.until((m) => m === "pong");
  const b = await listen(), closed = new Promise((done) => { b.socket.onclose = (e) => done(e.code); }); b.socket.send("hello");
  assert.equal(await closed, 1008); a.socket.close();
});

test("one address cannot ask without end", async () => {
  const ip = address(); let refused = 0;
  // The limit starts anew each minute, so twice as many as fit into one: a change of the minute in between does not matter
  for (let i = 0; i < 26; i++) refused += (await Promise.all(Array.from({ length: 10 }, () => ask("GET", "/v1/calls", { ip })))).filter((r) => r.status === 429).length;
  assert.ok(refused > 0, "some are refused"); assert.equal((await ask("GET", "/v1/calls")).status, 200);
});

test("the servers are the ones of the website", () => {
  const site = [...readFileSync(new URL("../web/src/lib/servers.ts", root), "utf8").matchAll(/^  \["([^"]+)", texts\./gm)].map((m) => m[1]);
  const own = [...readFileSync(new URL("src/rules.ts", root), "utf8").match(/SERVERS = \[(.*?)\]/)[1].matchAll(/"([^"]+)"/g)].map((m) => m[1]);
  assert.ok(site.length > 3); assert.deepEqual(own, site);
});

const hunt = (more = {}, ip) => ask("PUT", "/v1/hunts", { ip, body: { game: "F1", server: "eahub.eu", hall: "MHF1X201", mark: "0a1b", by: "0a1b", quest: 1001, hunters: 2, size: 4, stage: "hall", ...more } });
const hunts = async (hall) => (await ask("GET", "/v1/hunts?game=F1")).hunts.filter((h) => h.hall === hall);

test("a quest is shown live from its posting to its end, and silence ends it", async () => {
  const l = await listen(); assert.ok(Array.isArray((await l.until((m) => m.type === "all")).hunts));
  assert.equal((await hunt()).status, 200);
  const [h] = await hunts("MHF1X201"); assert.deepEqual([h.quest, h.hunters, h.size, h.stage, h.ends, h.mark], [1001, 2, 4, "hall", null, "0a1b"]);
  await l.until((m) => m.type === "hunt" && m.hunt.id === h.id);
  await hunt({ mark: "ffff", quest: 1002 }); assert.equal((await hunts("MHF1X201")).length, 2, "two groups in a hall");
  await hunt({ hunters: 3, stage: "quest", left: 2400 }); const gone = await l.until((m) => m.hunt?.id === h.id && m.hunt.stage === "quest");
  assert.ok(Math.abs(gone.hunt.ends - Date.now() - 2_400_000) < 5000); assert.equal(gone.hunt.since, h.since);
  await hunt({ hunters: 3, stage: "quest", left: 2395 }); assert.equal((await hunts("MHF1X201")).find((x) => x.id === h.id).ends, gone.hunt.ends, "a small step is no news");
  assert.equal(l.heard.filter((m) => m.type === "hunt" && m.hunt.id === h.id).length, 2);
  assert.equal((await hunt({ stage: "over" })).status, 200); await l.until((m) => m.type === "hunt-over" && m.id === h.id);
  await wait(5500); assert.deepEqual(await hunts("MHF1X201"), []); assert.equal(l.heard.filter((m) => m.type === "hunt-over").length >= 2, true);
  assert.equal((await hunt({ stage: "over" })).status, 200, "nothing there is no error"); l.socket.close();
});

test("the next hunter goes on with the quest when the first one leaves", async () => {
  await hunt({ hall: "MHF1X202", stage: "quest", left: 1800 }); const [h] = await hunts("MHF1X202");
  await hunt({ hall: "MHF1X202", stage: "quest", left: 1800, hunters: 1, by: "77aa" }); const now = await hunts("MHF1X202");
  assert.deepEqual([now.length, now[0].id, now[0].hunters], [1, h.id, 1]);
  await hunt({ hall: "MHF1X202", stage: "quest", left: 1800, hunters: 2 }); assert.equal((await hunts("MHF1X202"))[0].hunters, 1, "who is on the way out is not heard");
  await hunt({ hall: "MHF1X202", stage: "over" }); assert.equal((await hunts("MHF1X202")).length, 1, "who left does not end it");
  await hunt({ hall: "MHF1X202", stage: "over", by: "77aa" }); assert.equal((await hunts("MHF1X202")).length, 0);
});

test("who leaves a hunt and posts again has two quests on the list, each with its own news and flare", async () => {
  const hall = "MHF1X203", list = async () => (await hunts(hall)).sort((a, b) => a.stage.localeCompare(b.stage));
  await hunt({ hall, stage: "quest", left: 1800, hunters: 3 }); await hunt({ hall, stage: "quest", left: 1800, by: "77aa" }); // the others hunt on
  await hunt({ hall, hunters: 1 }); let [waits, runs] = await list();
  assert.deepEqual([waits.stage, waits.hunters, runs.stage, runs.hunters], ["hall", 1, "quest", 2]);
  await hunt({ hall, stage: "quest", left: 1790, by: "77aa", hunters: 1 }); await hunt({ hall, hunters: 3 });
  assert.deepEqual((await list()).map((h) => [h.id, h.hunters]), [[waits.id, 3], [runs.id, 1]]);
  const body = { game: "F1", server: "eahub.eu", hall, mark: "0a1b", by: "0a1b", on: true, name: "Aria" }; assert.equal((await ask("PUT", "/v1/flares", { body })).status, 200);
  const calls = (await ask("GET", "/v1/calls?game=F1")).calls.filter((c) => c.hall === hall); assert.deepEqual(calls.map((c) => c.id), [waits.id]);
  await hunt({ hall, stage: "over" }); assert.deepEqual((await list()).map((h) => h.id), [runs.id]);
  await hunt({ hall, hunters: 1 }); await hunt({ hall, stage: "over", by: "77aa" }); assert.deepEqual((await list()).map((h) => h.stage), ["hall"]);
  // The other way round: the poster is back before the next one has spoken
  await hunt({ hall, stage: "over" }); await hunt({ hall }); await hunt({ hall, stage: "quest", left: 1800, by: "77aa" }); assert.equal((await list()).length, 2);
});

test("wrong quests are refused, and one address has four at most", async () => {
  for (const [more, code] of [[{ hall: "ZABC01" }, "wrong-hall"], [{ hall: "Zabcde01" }, "wrong-hall"], [{ locked: 1 }, "wrong-locked"], [{ server: "192.168.1.13" }, "wrong-server"], [{ mark: "xyz" }, "wrong-mark"], [{ by: null }, "wrong-mark"], [{ quest: 7777 }, "wrong-quest"], [{ hunters: 5 }, "wrong-hunters"], [{ size: 1 }, "wrong-hunters"],
    [{ stage: "x" }, "wrong-stage"], [{ stage: "quest" }, "wrong-left"], [{ stage: "quest", left: 9999 }, "wrong-left"]]) assert.equal((await hunt(more)).error, code, JSON.stringify(more));
  const ip = address(), codes = [];
  for (let i = 0; i < 5; i++) codes.push((await hunt({ hall: `MHF1X30${i}` }, ip)).status);
  assert.deepEqual(codes, [200, 200, 200, 200, 429]);
});

test("the game gets flares and quests as lines, its own server first", async () => {
  await call({ server: "eahub.eu", name: "Far Away", counted: true }); await call({ server: "psp.mgn.pub", name: "Near By", quest: null, free: 2 });
  await hunt({ server: "psp.mgn.pub", hall: "MHF1X400" }); await hunt({ server: "psp.mgn.pub", hall: "MHF1X402", stage: "quest", left: 1500 }); await hunt({ hall: "MHF1X401" });
  const r = await fetch(`${AT}/v1/board?game=F1&server=psp.mgn.pub`, { headers: { "CF-Connecting-IP": address() } }), text = await r.text(), all = text.split("\n");
  assert.match(r.headers.get("content-type"), /^text\/plain/);
  assert.match(all[0], /^S [0-9a-f]{16} psp\.mgn\.pub MHPSP003 0 h 2 0 \d Near By$/);
  assert.ok(all.some((x) => /^S [0-9a-f]{16} eahub\.eu MHPSP003 1001 h 3 1 \d Far Away$/.test(x)), text);
  assert.ok(all.includes("Q MHF1X400 0a1b 1001 h 2 4 0") && /Q MHF1X402 0a1b 1001 q 2 4 1(500|49\d)\n/.test(text) && !text.includes("MHF1X401"), text);
  assert.match(all.at(-3), /^V \d+$/); assert.deepEqual(all.slice(-2), [".", ""]);
  assert.equal((await ask("GET", "/v1/board?server=psp.mgn.pub")).error, "wrong-game"); assert.equal((await ask("GET", "/v1/board?game=F1&server=x")).error, "wrong-server");
  assert.equal((await call({ counted: 1 })).error, "wrong-counted");
});

test("a hunter calls for help from inside the game, and the flare follows its quest", async () => {
  const l = await listen(), at = { server: "socom.cc", hall: "MHF1X403" }, place = { game: "F1", server: "socom.cc", hall: "MHF1X403", mark: "0a1b" };
  const flare = (more = {}, ip) => ask("PUT", "/v1/flares", { body: { ...place, on: true, name: "Aria<b>", mod: "1.25.0", ...more }, ip });
  const calls = async () => (await ask("GET", "/v1/calls")).calls.filter((c) => c.hall === "MHF1X403");
  assert.equal((await flare()).error, "gone", "the quest has to be there first");
  await hunt(at); assert.equal((await flare()).status, 200);
  const [c] = await calls(); assert.deepEqual([c.quest, c.free, c.stage, c.counted, c.name, c.mod], [1001, 2, "hall", true, "Ariab", "1.25.0"]);
  await l.until((m) => m.type === "call" && m.call.id === c.id);
  await hunt({ ...at, hunters: 3, stage: "quest", left: 2400 }); const now = (await calls())[0]; assert.deepEqual([now.id, now.free, now.stage, now.since], [c.id, 1, "quest", c.since]);
  await flare(); assert.equal((await calls()).length, 1, "twice is once");
  await hunt({ ...at, hunters: 4, stage: "quest", left: 2300 }); assert.equal((await calls()).length, 0, "nobody is called to a full quest");
  await hunt({ ...at, hunters: 2, stage: "quest", left: 2200 }); assert.equal((await calls())[0].free, 2, "there is room again");
  await hunt({ ...at, hunters: 2, stage: "quest", left: 500 }); assert.equal((await calls()).length, 0, "nor in the last ten minutes");
  await hunt({ ...at, hunters: 2, stage: "quest", left: 1500 }); assert.equal((await calls()).length, 1);
  await flare({ on: false }); assert.equal((await calls()).length, 0); assert.equal((await hunts("MHF1X403")).length, 1, "the quest stays");
  await flare(); await hunt({ ...at, stage: "over" }); assert.equal((await calls()).length, 0, "it ends with the quest");
  await hunt(at); assert.equal((await calls()).length, 0, "the next quest has none"); await flare();
  await wait(5500); assert.equal((await calls()).length, 0, "and with silence");
  for (const [more, code] of [[{ hall: "ZABCDE01" }, "wrong-hall"], [{ mark: 1 }, "wrong-mark"], [{ on: 1 }, "wrong-on"], [{ mod: "x" }, "wrong-mod"], [{ server: "10.0.0.1" }, "wrong-server"]]) assert.equal((await flare(more)).error, code);
  const ip = address(), codes = []; await hunt(at);
  for (let i = 0; i < 7; i++) { codes.push((await flare({}, ip)).status); await flare({ on: false }, ip); }
  assert.deepEqual(codes, [200, 200, 200, 200, 200, 200, 429], "not again and again");
  l.socket.close();
});

test("a game on another server gets the flares alone", async () => {
  await hunt({ hall: "MHF1X404" }); await call({ hall: "MHF1X405" });
  const r = await fetch(`${AT}/v1/board?game=F1&server=-`, { headers: { "CF-Connecting-IP": address() } }), text = await r.text();
  assert.ok(text.includes(" MHF1X405 ") && !/^Q /m.test(text) && /\nV \d+\n\.\n$/.test(text), text);
});

test("the game's question waits for news of its server and of flares, and for nothing else", async () => {
  const get = async (since, server = "eahub.eu") => { const from = Date.now(), text = await (await fetch(`${AT}/v1/board?game=F1&server=${server}&since=${since}`, { headers: { "CF-Connecting-IP": address() } })).text(); return { text, took: Date.now() - from, v: text.match(/^V (\d+)$/m)[1] }; };
  await wait(5000); // what the other tests left is over
  const first = await get(0); assert.ok(first.took < 1000, "nothing known: at once");
  const quiet = await get(first.v); assert.ok(quiet.took > 1800 && quiet.v === first.v, `waits: ${quiet.took}`);
  const waits = get(first.v), elsewhere = get(first.v, "psp.mgn.pub"); await wait(300); await hunt({ server: "eahub.eu", hall: "MHF1X406" });
  const news = await waits; assert.ok(news.took < 1500 && news.text.includes("Q MHF1X406 ") && news.v !== first.v, news.text);
  await elsewhere;
  const flare = get(news.v); await wait(300); await ask("PUT", "/v1/flares", { body: { game: "F1", server: "eahub.eu", hall: "MHF1X406", mark: "0a1b", on: true, name: "Aria", mod: null } });
  const lit = await flare; assert.ok(lit.took < 1500 && /^S .* eahub\.eu MHF1X406 /m.test(lit.text), lit.text);
  assert.ok((await get(news.v)).took < 1000, "what was missed comes at once");
});

test("a quest whose game falls silent ends soon with its flare, one that goes on stays", async () => {
  assert.equal((await hunt({ keep: 1 })).error, "wrong-keep");
  const at = { hall: "MHF1X407", keep: 2 }, l = await listen();
  assert.equal((await hunt(at)).status, 200);
  await ask("PUT", "/v1/flares", { body: { game: "F1", server: "eahub.eu", hall: "MHF1X407", mark: "0a1b", on: true, name: "Aria", mod: null } });
  const c = await l.until((m) => m.call?.hall === "MHF1X407");
  for (let i = 0; i < 3; i++) { await wait(1300); await hunt(at); } assert.equal((await hunts("MHF1X407")).length, 1, "it goes on");
  const from = Date.now(); await l.until((m) => m.type === "gone" && m.id === c.call.id); assert.ok(Date.now() - from < 2600, "gone two seconds after the last word");
  await l.until((m) => m.type === "hunt-over" && m.id === c.call.id); l.socket.close();
});

test("the hunters of a quest are named, the host first", async () => {
  const at = { hall: "MHF1X408" }, read = async (server = "eahub.eu") => (await (await fetch(`${AT}/v1/board?game=F1&server=${server}`, { headers: { "CF-Connecting-IP": address() } })).text());
  assert.equal((await hunt({ ...at, names: "Aria" })).error, "wrong-names");
  await hunt(at); assert.deepEqual((await hunts(at.hall))[0].names, [], "they may be missing"); assert.match(await read(), /^Q MHF1X408 0a1b 1001 h 2 4 0$/m);
  await hunt({ ...at, names: ["Aria", "B,o\n<b>", "too many"] }); await wait(3100);
  assert.deepEqual((await hunts(at.hall))[0].names, ["Aria", "Bob"]); assert.match(await read(), /^Q MHF1X408 0a1b 1001 h 2 4 0 Aria,Bob$/m);
  await ask("PUT", "/v1/flares", { body: { game: "F1", server: "eahub.eu", hall: at.hall, mark: "0a1b", on: true, name: "Bob", mod: null } });
  for (const server of ["eahub.eu", "-"]) assert.match(await read(server), /^S \w{16} eahub\.eu MHF1X408 1001 h 2 1 \d+ Bob,Aria,Bob$/m);
});

test("the code of a private world is only told to who has it, and its quests and locked ones only to games", async () => {
  const ip = address(), read = async (world, more = "", from = ip) => (await (await fetch(`${AT}/v1/board?game=F1&server=eahub.eu${world ? `&world=${world}` : ""}${more}`, { headers: { "CF-Connecting-IP": from } })).text());
  const l = await listen(); await l.until((m) => m.type === "all");
  const before = await read("ZAB3DE"), version = before.match(/^V (\d+)$/m)[1];
  const waits = read("ZAB3DE", `&since=${version}`); await wait(200);
  assert.equal((await hunt({ hall: "ZAB3DE04", stage: "quest", left: 1800, names: ["Aria", "Bob"] })).status, 200);
  assert.match(await waits, /^Q ZAB3DE04 0a1b 1001 q 2 4 1(800|79\d) Aria,Bob$/m, "news comes at once");
  for (const world of [undefined, "ZAB3DF"]) { const text = await read(world); assert.ok(!text.includes("AB3DE"), "the code is not told"); assert.match(text, /^Q Z\*{5}04 0a1b 1001 q 2 4 1(800|79\d) Aria,Bob$/m); }
  await hunt({ hall: "MHF1X409", locked: true, names: ["Nyra"] });
  assert.match(await read(), /^Q MHF1X409 0a1b 1001 H 2 4 0 Nyra$/m);
  await wait(3100); const all = JSON.stringify(l.heard) + (await ask("GET", "/v1/hunts")).text + (await ask("GET", "/v1/stats")).text;
  for (const secret of ["ZAB3DE", "MHF1X409", "Nyra"]) assert.ok(!all.includes(secret), secret);
  for (const hall of ["ZAB3DE04", "MHF1X409"]) assert.ok([400, 409].includes((await ask("PUT", "/v1/flares", { body: { game: "F1", server: "eahub.eu", hall, mark: "0a1b", on: true, name: "Nyra", mod: null } })).status), hall);
  await hunt({ hall: "MHF1X409" }); await l.until((m) => m.hunt?.hall === "MHF1X409");
  assert.equal((await ask("GET", "/v1/board?game=F1&server=eahub.eu&world=MHPSP0")).error, "wrong-world");
  await hunt({ hall: "ZAB3DE04", stage: "quest", left: 1700 });
  const other = address(); for (let i = 0; i < 10; i++) assert.match(await read(`ZAAAA${i}`, "", other), /\n\.\n$/);
  const late = await read("ZAB3DE", "", other); assert.ok(late.endsWith(".\n") && !late.includes("ZAB3DE"), "nobody finds a code by trying");
  l.socket.close();
});
