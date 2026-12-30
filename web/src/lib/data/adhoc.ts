import { randomFillSync } from "node:crypto";
import { connect } from "node:net";
import { type Hall, HALLS, SERVERS, type ServerNow, type ServersNow, WORLDS } from "../servers.ts";

const PORT = 27312;
const VISITOR = "MHF1X"; // the mod's own name when it only counts
const SIZES: Record<number, number> = { 2: 139, 3: 5, 4: 15, 5: 1, 6: 7, 7: 193 }; // of the server's messages, by their first byte
const NAME_SIZE = 128;
const PATIENCE = 5000; // ms for one server
const KEEP = 30_000; // ms: everybody who looks in this time gets the same answer

const spell = (bytes: Buffer) => bytes.toString("latin1").split("\0")[0];
/** A name as its hunter typed it, without what could upset a page. */
export const cleanName = (name: string) => name.replace(/[\p{C}\uFFFD]/gu, "").trim().slice(0, 24) || "?";
const nameOf = (bytes: Buffer) => cleanName(bytes.subarray(0, Math.max(0, bytes.indexOf(0))).toString("utf8"));

/** Which hall a group is. "secret" = one of a private world, null = none of the game's halls. */
export function hallOf(group: string): { world: number; hall: number } | "secret" | null {
  const world = WORLDS.findIndex((w) => group.startsWith(`${w.group}0`));
  if (world >= 0 && /^\d$/.test(group.slice(7))) return { world, hall: Number(group[7]) };
  return /^Z[A-Z0-9]{5}0\d$/.test(group) ? "secret" : null;
}

/** Asks one server as the game does: the list of open groups, then a short visit to each public hall. */
export function askServer(host: string, place: string, port = PORT, patience = PATIENCE): Promise<ServerNow> {
  return new Promise((done) => {
    const now: ServerNow = { host, place, answers: false, halls: [], secret: 0 };
    const visits: Hall[] = [];
    let at = -1;
    let rest: Buffer = Buffer.alloc(0);
    const socket = connect({ host, port, family: 4 });
    const end = () => {
      clearTimeout(clock);
      socket.destroy();
      now.halls = visits.filter(({ hunters }) => hunters.length).sort((a, b) => a.world - b.world || a.hall - b.hall);
      done(now);
    };
    const clock = setTimeout(end, patience);
    const next = () => {
      const hall = visits[++at];
      if (!hall) return end();
      socket.write(Buffer.concat([Buffer.from([2]), Buffer.from(`${WORLDS[hall.world].group}0${hall.hall}`, "latin1")]));
    };
    const message = (m: Buffer) => {
      if (m[0] === 4 && !now.answers) {
        const group = spell(m.subarray(1, 9));
        const hall = hallOf(group);
        if (hall === "secret") now.secret++;
        else if (hall) visits.push({ ...hall, hunters: [] });
      } else if (m[0] === 5 && !now.answers) {
        now.answers = true;
        next();
      } else if (m[0] === 2 && visits[at]) {
        const name = nameOf(m.subarray(1, 1 + NAME_SIZE));
        if (name !== VISITOR && visits[at].hunters.length < HALLS.length) visits[at].hunters.push(name);
      } else if (m[0] === 6 && visits[at]) {
        socket.write(Buffer.from([3])); // the hall's address comes after everybody in it
        next();
      }
    };
    socket.on("connect", () => {
      const login = Buffer.alloc(1 + 6 + NAME_SIZE + 9);
      login[0] = 1;
      login[1] = 2; // an address nobody's network card has
      randomFillSync(login, 2, 5);
      login.write(VISITOR, 7, "latin1");
      login.write("ULUS10084", 7 + NAME_SIZE, "latin1");
      socket.write(Buffer.concat([login, Buffer.from([4])]));
    });
    socket.on("data", (data) => {
      rest = Buffer.concat([rest, data as Buffer]);
      while (rest.length) {
        const size = SIZES[rest[0]];
        if (!size) return end(); // no ad hoc server
        if (rest.length < size) return;
        const m = rest.subarray(0, size);
        rest = rest.subarray(size);
        message(m);
      }
    });
    socket.on("error", end);
    socket.on("close", end);
  });
}

let last: Promise<ServersNow> | null = null;
let until = 0;

export function serversNow(): Promise<ServersNow> {
  if (!last || Date.now() > until) {
    until = Date.now() + KEEP;
    last = Promise.all(SERVERS.map(([host, place]) => askServer(host, place))).then((servers) => ({ at: Date.now(), servers }));
  }
  return last;
}
