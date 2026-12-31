"use client";

import { useEffect, useState } from "react";
import { kept } from "./kept";
import type { OwnServerNow } from "./servers";
import { asset } from "./site";
import words from "#locale/online.json" with { type: "json" };

const texts = words.ownServers;

export interface OwnServer { host: string; name: string; report: string }

/** The servers a visitor added, on their device only. */
export const ownServers = kept<{ servers: OwnServer[] }>("mhf1x-servers", { servers: [] });
export const MOST_OWN = 8;

export const keepServer = (server: OwnServer) => ownServers.write({ servers: [...ownServers.read().servers.filter(({ host }) => host !== server.host), server].slice(-MOST_OWN) });
export const forgetServer = (host: string) => ownServers.write({ servers: ownServers.read().servers.filter((server) => server.host !== host) });

/** Asks the site to look at one server. Its errors can be shown as they are. */
export async function askOwn(host: string, report: string): Promise<OwnServerNow> {
  const answer = await fetch(asset(`/api/server/?host=${encodeURIComponent(host)}&report=${encodeURIComponent(report)}&build=${process.env.BUILD}`)).catch(() => null);
  const said = await answer?.json().catch(() => null);
  if (!answer?.ok) throw new Error(said?.error ?? texts.theServerCouldNotBe);
  return said;
}

/** What each of these servers says now, asked again whenever `round` changes. No entry = still being asked, null = it could not be. */
export function useOwnNow(servers: OwnServer[], round: number | undefined) {
  const [now, setNow] = useState<Record<string, OwnServerNow | null>>({});
  const all = JSON.stringify(servers.map(({ host, report }) => [host, report]));
  useEffect(() => {
    let left = false;
    for (const [host, report] of JSON.parse(all) as [string, string][]) {
      askOwn(host, report).catch(() => null).then((answer) => !left && setNow((was) => ({ ...was, [host]: answer })));
    }
    return () => { left = true; };
  }, [all, round]);
  return now;
}
