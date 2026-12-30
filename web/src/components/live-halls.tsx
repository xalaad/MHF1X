"use client";

import { useEffect, useState } from "react";
import { plural } from "@/lib/labels";
import { forgetServer, keepServer, type OwnServer, ownServers, useOwnNow } from "@/lib/own-servers";
import { HALLS, hunters, isHost, MOST, type OwnServerNow, type ServerNow, type ServersNow, WORLDS } from "@/lib/servers";
import { useAnswer } from "@/lib/use-answer";
import { AddServer } from "./add-server";

const EVERY = 45_000; // ms, while the page is in view

interface Line extends ServerNow {
  title: string;
  own?: OwnServer;
  more?: OwnServerNow;
  waiting?: boolean;
}

/** The servers that answer now, with their worlds, halls and hunters, like the game's own online screen. */
export function LiveHalls() {
  const { data, failed, again } = useAnswer<ServersNow>("/api/servers/");
  const [chosen, setChosen] = useState<string | null>(null);
  const [world, setWorld] = useState<number | null>(null);
  const [adding, setAdding] = useState(false);
  const [guest, setGuest] = useState<OwnServer | null>(null); // the one in the page's address
  const { servers: mine } = ownServers.use();
  const own = guest && mine.every(({ host }) => host !== guest.host) ? [...mine, guest] : mine;
  const ownNow = useOwnNow(own, data?.at);

  useEffect(() => {
    const asked = new URLSearchParams(location.search);
    const host = asked.get("server")?.trim().toLowerCase() ?? "";
    if (!isHost(host)) return;
    setGuest({ host, name: host, report: asked.get("report") ?? "" });
    setChosen(host);
  }, []);

  useEffect(() => {
    const timer = setTimeout(() => {
      if (!document.hidden) again();
    }, EVERY);
    const back = () => {
      if (!document.hidden && data && Date.now() - data.at > EVERY) again();
    };
    document.addEventListener("visibilitychange", back);
    return () => {
      clearTimeout(timer);
      document.removeEventListener("visibilitychange", back);
    };
  }, [data, again]);

  if (!data) {
    return (
      <div className="panel min-h-[32rem] p-4" aria-live="polite">
        {failed ? <><p>The servers could not be asked just now.</p><button type="button" className="button mt-3" onClick={again}>Try again</button></> : <p className="text-dust">Asking the servers who is there…</p>}
      </div>
    );
  }
  const open = data.servers.filter(({ answers }) => answers).sort((a, b) => hunters(b) - hunters(a));
  const silent = data.servers.length - open.length;
  const added: Line[] = own.filter(({ host }) => open.every((one) => one.host !== host)).map((server) => {
    const now = ownNow[server.host];
    return { ...(now ?? { answers: false, halls: [], secret: 0 }), host: server.host, place: server.name === server.host ? "Added by you" : server.host, title: server.name, own: server, more: now ?? undefined, waiting: now === undefined };
  });
  const lines: Line[] = [...open.map((one) => {
    const own = mine.find(({ host }) => host === one.host);
    return { ...one, title: own?.name ?? one.host, place: own && own.name !== own.host ? one.host : one.place, own, more: (own && ownNow[one.host]) ?? undefined };
  }), ...added];
  const server = lines.find(({ host }) => host === chosen) ?? lines[0];
  const adder = adding && <AddServer close={() => setAdding(false)} added={(host) => { setChosen(host); setWorld(null); setAdding(false); }} />;
  if (!server) {
    return <div className="panel min-h-[32rem] p-4"><p>None of the {data.servers.length} public servers answers now.</p><div className="mt-3 flex flex-wrap gap-3"><button type="button" className="button" onClick={again}>Ask again</button><button type="button" className="button quiet" onClick={() => setAdding(true)}>Add a server</button></div>{adder}</div>;
  }
  const inWorld = (n: number) => server.halls.filter((hall) => hall.world === n);
  const at = world ?? server.halls[0]?.world ?? 0;
  const total = lines.reduce((sum, one) => sum + hunters(one), 0);

  return (
    <div className="panel">
      <div className="bar-title flex flex-wrap items-center justify-between gap-x-4">
        <h2 aria-live="polite">{total ? `${plural(total, "hunter")} online now` : "Nobody is online now"}</h2>
        <span className="flex gap-5"><button type="button" className="link min-h-11 font-normal" onClick={() => setAdding(true)}>Add a server</button><button type="button" className="link min-h-11 font-normal" onClick={again}>Refresh</button></span>
      </div>
      <div className="grid lg:grid-cols-[19rem_1fr]">
        <div role="group" aria-label="Servers" className="lg:border-r lg:border-slate">
          {lines.map((one) => (
            <button key={one.host} type="button" className="row" aria-pressed={one === server} onClick={() => { setChosen(one.host); setWorld(null); }}>
              <span className="min-w-0 leading-tight"><span className="block truncate">{one.title}</span><span className="block truncate text-base opacity-80">{one.place}</span></span>
              <span className={`numbers ml-auto ${hunters(one) ? "text-note" : "text-dust"}`}>{one.answers ? hunters(one) : one.waiting ? "…" : "Off"}</span>
            </button>
          ))}
          {silent > 0 && <p className="px-3 py-2 text-base text-dust">{plural(silent, "server")} without an answer</p>}
        </div>
        <div className="min-w-0">
          {server.own && (
            <div className="flex flex-wrap items-center gap-x-5 border-b border-slate px-3 py-1">
              <p className="mr-auto min-w-0 break-words">{server.waiting ? "Asking it who is there…" : !server.answers ? "It does not answer the website now." : server.more?.players != null ? `${plural(server.more.players, "player")} in all games` : "It is asked directly"}{server.more?.others.map(({ name, hunters }) => `, ${hunters} in ${name}`)}</p>
              {server.own === guest && <button type="button" className="link min-h-11" onClick={() => keepServer(guest)}>Keep it here</button>}
              {server.own !== guest && <button type="button" className="link min-h-11" onClick={() => { if (guest?.host === server.host) setGuest(null); forgetServer(server.host); }}>Remove</button>}
            </div>
          )}
          <div role="group" aria-label="Worlds" className="grid grid-cols-2 border-b border-slate sm:grid-cols-4">
            {WORLDS.map(({ name }, n) => {
              const count = inWorld(n).reduce((sum, hall) => sum + hall.hunters.length, 0);
              return <button key={name} type="button" className="row justify-between" aria-pressed={n === at} onClick={() => setWorld(n)}>{name}<span className={`numbers ${count ? "text-note" : "text-dust"}`}>{count}</span></button>;
            })}
          </div>
          <p className="px-3 pt-2 text-base text-dust">{WORLDS[at].about}{server.secret > 0 && `. ${plural(server.secret, "private hall")} open on this server`}</p>
          <ul className="grid gap-x-6 p-3 sm:grid-cols-2">
            {[...HALLS].map((letter, n) => {
              const inside = inWorld(at).find(({ hall }) => hall === n)?.hunters ?? [];
              return (
                <li key={letter} className="min-h-14 border-b border-weave-light py-1.5">
                  <div className="flex items-center gap-3">
                    <h3 className={inside.length ? "font-bold" : "text-dust"}>Hall {letter}</h3>
                    <span aria-hidden="true" className="flex gap-0.5">{Array.from({ length: MOST }, (_, i) => <span key={i} className={`h-3 w-2 ${i < inside.length ? (inside.length >= MOST ? "bg-most" : "bg-jade") : "bg-weave-light"}`} />)}</span>
                    <span className={`numbers ml-auto ${inside.length ? "text-note" : "text-dust"}`}>{inside.length >= MOST ? "Full" : inside.length || "Empty"}</span>
                  </div>
                  {inside.length > 0 && <p className="text-base break-words">{inside.join(", ")}</p>}
                </li>
              );
            })}
          </ul>
        </div>
      </div>
      {adder}
    </div>
  );
}
