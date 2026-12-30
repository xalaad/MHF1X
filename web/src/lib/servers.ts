/** The public ad hoc servers, as in asm/net.asm. */
export const SERVERS: [host: string, place: string][] = [
  ["socom.cc", "France"],
  ["psp.mgn.pub", "Alaska, USA"],
  ["eahub.eu", "France"],
  ["psi-hate.com", "Minnesota, USA"],
  ["jpa36a7.glddns.com", "Sao Paulo, Brazil"],
  ["sayaakanlawan.my.id", "Indonesia"],
  ["adhoc.gamesnexus.ovh", "Milan, Italy"],
];

/** The worlds of the mod. A hall's group is the world's letters, a 0 and the hall's number. */
export const WORLDS: { name: string; group: string; about: string }[] = [
  { name: "Public", group: "MHPSP0", about: "For everybody, also without the mod" },
  { name: "Low Rank", group: "MHF1X2", about: "For hunters with MHF1X" },
  { name: "High Rank", group: "MHF1X3", about: "For hunters with MHF1X" },
  { name: "Events", group: "MHF1X4", about: "For hunters with MHF1X" },
];
export const HALLS = "ABCDEFGHIJ";
export const MOST = 10;

export interface Hall {
  world: number;
  hall: number;
  hunters: string[];
}

export interface ServerNow {
  host: string;
  place: string;
  answers: boolean;
  halls: Hall[];
  /** Halls of private worlds: only how many, never their code. */
  secret: number;
}

/** A server that a visitor added, with what else is known from its live data. */
export interface OwnServerNow extends ServerNow {
  /** Where it publishes who is there. Empty = nowhere, it was asked directly. */
  report: string;
  /** Players of all games, if it says so. */
  players: number | null;
  /** The other Monster Hunter games of the PSP. */
  others: { name: string; hunters: number }[];
}

/** A name like play.example.com or an IPv4 address, without a port. */
export const isHost = (host: string) => host.length < 254 && /^[a-z\d]([a-z\d-]*[a-z\d])?(\.[a-z\d]([a-z\d-]*[a-z\d])?)+$/i.test(host);

export interface ServersNow {
  at: number;
  servers: ServerNow[];
}

export const hunters = ({ halls }: ServerNow) => halls.reduce((sum, hall) => sum + hall.hunters.length, 0);
