import { lookup } from "node:dns/promises";
import { get as getHttp } from "node:http";
import { get as getHttps } from "node:https";
import { BlockList, isIPv4 } from "node:net";
import { type Hall, HALLS, isHost, type OwnServerNow } from "../servers.ts";
import { askServer, cleanName, hallOf } from "./adhoc.ts";

/** Something the visitor can do something about. Its text is shown as it is. */
export class Refused extends Error {}

// The address comes from anybody. So only public ones are asked, at the ports of ad hoc servers and their live data, and
// always at the very IP that was checked: a name could lead somewhere else the second time.
const PRIVATE = new BlockList();
for (const [net, bits] of [
  ["0.0.0.0", 8], ["10.0.0.0", 8], ["100.64.0.0", 10], ["127.0.0.0", 8], ["169.254.0.0", 16], ["172.16.0.0", 12], ["192.0.0.0", 24], ["192.0.2.0", 24], ["192.88.99.0", 24],
  ["192.168.0.0", 16], ["198.18.0.0", 15], ["198.51.100.0", 24], ["203.0.113.0", 24], ["224.0.0.0", 3],
] as const) PRIVATE.addSubnet(net, bits);
export const isPublic = (ip: string) => isIPv4(ip) && !PRIVATE.check(ip);

export interface Limits {
  allowed: (ip: string) => boolean;
  reportPorts: number[];
  port: number;
  patience: number;
}
const LIMITS: Limits = { allowed: isPublic, reportPorts: [80, 443, 27315], port: 27312, patience: 4000 };
const MOST_BYTES = 3 << 20;

const late = <T>(ms: number, then: T) => new Promise<T>((done) => setTimeout(done, ms, then).unref());

/** The IP to ask. Refuses names that lead into a private network. */
async function ipOf(host: string, { allowed, patience }: Limits): Promise<string> {
  if (!isHost(host)) throw new Refused("That is not an address. It looks like socom.cc or 185.10.20.30, without a port.");
  const found = await Promise.race([lookup(host, { family: 4, all: true }).catch(() => []), late(patience, [])]);
  if (!found.length) throw new Refused("No server has this name. Is it spelled right?");
  if (!found.every(({ address }) => allowed(address))) throw new Refused("This address is in a private network, which a website cannot reach. MHX on your phone or PC can: add it there.");
  return found[0].address;
}

/** One page of a server's live data. Where it leads on, as from socom.cc to www.socom.cc, is checked just like the first address. */
async function read(address: string, limits: Limits, hops = 2): Promise<string> {
  const url = new URL(address);
  const secure = url.protocol === "https:";
  if (!secure && url.protocol !== "http:") throw new Refused("The live data has to be at an http or https address.");
  if (!limits.reportPorts.includes(Number(url.port) || (secure ? 443 : 80))) throw new Refused(`The live data can only be read at the ports ${limits.reportPorts.join(", ")}.`);
  const ip = await ipOf(url.hostname, limits);
  return new Promise((done, fail) => {
    const ask = (secure ? getHttps : getHttp)(url, {
      signal: AbortSignal.timeout(limits.patience),
      headers: { "User-Agent": "MHF1X" },
      auth: undefined,
      agent: false,
      lookup: (_name, options, back) => (options.all ? back(null, [{ address: ip, family: 4 }]) : back(null, ip, 4)),
    }, (answer) => {
      const on = answer.headers.location;
      if ([301, 302, 307, 308].includes(answer.statusCode!) && on && hops && URL.canParse(on, url)) { answer.destroy(); return done(read(new URL(on, url).href, limits, hops - 1)); }
      if (answer.statusCode !== 200) { answer.destroy(); return fail(new Error(String(answer.statusCode))); }
      const parts: Buffer[] = [];
      let size = 0;
      answer.on("data", (part: Buffer) => {
        size += part.length;
        if (size > MOST_BYTES) answer.destroy(new Error("too much"));
        else parts.push(part);
      });
      answer.on("end", () => done(Buffer.concat(parts).toString("utf8")));
      answer.on("error", fail);
    });
    ask.on("error", fail);
  });
}

interface Told { name: string; ids: string[]; count: number; groups: { name: string; count: number; users: string[] }[] }

const GAMES = [
  { name: "Freedom", ids: ["ULUS10084", "ULES00318", "ULJM05066"], names: /^monster hunter( freedom| portable)?$/i, halls: /^(MHPSP|MHF1X)/ },
  { name: "Freedom 2", ids: ["ULUS10266", "ULES00851", "ULJM05156"], names: /^monster hunter (2|freedom 2|portable 2nd)$/i, halls: /^$^/ },
  { name: "Freedom Unite", ids: ["ULUS10391", "ULES01213", "ULJM05500"], names: /^monster hunter (2g|freedom unite|portable 2nd g)$/i, halls: /^MHP2Q/ },
  { name: "Portable 3rd", ids: ["ULJM05800", "NPJH55800"], names: /^monster hunter (3|portable 3rd)$/i, halls: /^MHP3[QA]/ },
];

const text = (value: unknown) => (typeof value === "string" ? value : "");
const list = (value: unknown) => (Array.isArray(value) ? value.filter((one): one is Record<string, unknown> => !!one && typeof one === "object") : []);
const count = (value: unknown) => { const n = Number(value); return Number.isInteger(n) && n > 0 && n < 100_000 ? n : 0; };

const fromJson = (page: string): Told[] => {
  const root = JSON.parse(page) as { games?: unknown } | null;
  if (!Array.isArray(root?.games)) throw new Error("not live data");
  return list(root.games).slice(0, 500).map((game) => ({
    name: text(game.name), ids: Array.isArray(game.game_ids) ? game.game_ids.map(text) : [], count: count(game.usercount),
    groups: list(game.groups).slice(0, 300).map((group) => ({ name: text(group.name), count: count(group.usercount), users: list(group.users).slice(0, 32).map((user) => text(user.name)) })),
  }));
};

const plain = (xml: string) => xml.replace(/&(amp|lt|gt|quot|apos);/g, (_, name: string) => ({ amp: "&", lt: "<", gt: ">", quot: '"', apos: "'" })[name] ?? "");
const attribute = (tag: string, name: string) => plain(tag.match(new RegExp(`\\s${name}="([^"]*)"`))?.[1] ?? "");
/** The pieces after each opening tag, with what the tag says. */
const pieces = (xml: string, tag: string) => xml.split(`<${tag}`).slice(1).filter((piece) => /^[\s>]/.test(piece)).map((piece) => { const end = piece.indexOf(">"); return { says: piece.slice(0, end), inside: piece.slice(end + 1) }; });
const fromXml = (page: string): Told[] => {
  if (!/^\s*(<\?xml[^>]*>\s*)?(<\?[^>]*>\s*)*<prometheus[\s>]/.test(page)) throw new Error("not live data");
  return pieces(page, "game").slice(0, 500).map(({ says, inside }) => ({
    name: attribute(says, "name"), ids: [], count: count(attribute(says, "usercount")),
    groups: pieces(inside, "group").slice(0, 300).map((group) => ({ name: attribute(group.says, "name"), count: count(attribute(group.says, "usercount")), users: pieces(group.inside, "user").slice(0, 32).map((user) => plain(user.inside.split("<")[0])) })),
  }));
};

/** What a server publishes, as the site shows it. */
export function understand(page: string): Pick<OwnServerNow, "halls" | "secret" | "players" | "others"> {
  const games = page.trimStart().startsWith("<") ? fromXml(page) : fromJson(page);
  const halls: Hall[] = [];
  const others = new Map<string, number>();
  let secret = 0;
  for (const game of games) {
    const meant = GAMES.find(({ ids }) => game.ids.some((id) => ids.includes(id))) ?? GAMES.find((g) => game.groups.some(({ name }) => g.halls.test(name))) ?? GAMES.find(({ names }) => names.test(game.name));
    if (!meant) continue;
    if (meant !== GAMES[0]) { others.set(meant.name, (others.get(meant.name) ?? 0) + game.count); continue; }
    for (const { name, users } of game.groups) {
      const hall = hallOf(name);
      if (hall === "secret") secret++;
      else if (hall && users.length) halls.push({ ...hall, hunters: users.slice(0, HALLS.length).map(cleanName) });
    }
  }
  halls.sort((a, b) => a.world - b.world || a.hall - b.hall);
  return { halls, secret, players: games.reduce((sum, game) => sum + game.count, 0), others: [...others].filter(([, n]) => n).map(([name, hunters]) => ({ name, hunters })) };
}

/** Looks at a server of a visitor's choice: its live data where it says or at the usual places, or else like the game asks it. */
export async function ownServer(host: string, report: string, limits = LIMITS): Promise<OwnServerNow> {
  const ip = await ipOf(host, limits);
  const now: OwnServerNow = { host, place: "", answers: false, halls: [], secret: 0, report: "", players: null, others: [] };
  if (report && !URL.canParse(report)) throw new Refused("The address of the live data starts with http:// or https://.");
  const places = report ? [report] : [`https://${host}/data.json`, `http://${host}/data.json`, `http://${host}:27315/data.json`, `https://${host}/status.xml`, `http://${host}/status.xml`];
  const answers = await Promise.all(places.map((place) => read(place, limits).then((page) => ({ report: place, ...understand(page) })).catch((e) => { if (report && e instanceof Refused) throw e; return null; })));
  const good = answers.find((answer) => answer);
  if (good) return { ...now, ...good, answers: true };
  return { ...now, ...(await askServer(ip, "", limits.port, limits.patience + 1000)), host };
}

const KEEP = 30_000; // ms
const MOST_KEPT = 200;
const MOST_AT_ONCE = 20;
const known = new Map<string, { until: number; now: Promise<OwnServerNow> }>();
let asking = 0;

export function ownServerNow(host: string, report: string): Promise<OwnServerNow> {
  const key = `${host}\n${report}`;
  const had = known.get(key);
  if (had && had.until > Date.now()) return had.now;
  if (asking >= MOST_AT_ONCE) return Promise.reject(new Refused("Too many servers are being asked just now. Try again in a moment."));
  asking++;
  const now = ownServer(host, report).finally(() => asking--);
  known.delete(key);
  known.set(key, { until: Date.now() + KEEP, now });
  if (known.size > MOST_KEPT) known.delete(known.keys().next().value!);
  return now;
}
