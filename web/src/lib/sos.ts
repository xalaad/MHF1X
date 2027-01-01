"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import { WORLDS } from "./servers";

/** The SOS service. Its contract is in sos/README.md. */
const LOCAL = "http://127.0.0.1:27480"; // `npm run dev` in sos/, for a page opened with #sos-here while developing
const SERVICE = process.env.NEXT_PUBLIC_SOS_URL ?? (process.env.NODE_ENV === "development" && globalThis.location?.hash === "#sos-here" ? LOCAL : "https://sos.mhf1x.workers.dev");
const GAME = "F1";
const PING = 45_000; // ms: keeps the connection open, and shows when it is dead
const LONGEST_WAIT = 60_000;

export interface Flare {
  id: string;
  server: string;
  hall: string;
  quest: number | null;
  rank: "low" | "high" | "g" | null;
  stage: "hall" | "quest";
  free: number;
  name: string;
  coming: number;
  since: number;
}

/** A quest that hunters wait for or are in, with or without a flare. Their game reports it. */
export interface Hunt {
  id: string;
  server: string;
  hall: string;
  quest: number;
  hunters: number;
  size: number;
  /** Those whose names are known, the host first. */
  names?: string[];
  stage: "hall" | "quest";
  /** When its time is over. null before they leave. */
  ends: number | null;
  since: number;
}

const CLOSED = 600_000; // ms: nobody may enter in the last 10 minutes of a quest

/** Can somebody still join, and if not, why? */
export function joinable({ hunters, size, ends }: Hunt, now: number): "open" | "full" | "late" {
  return hunters >= size ? "full" : ends !== null && ends - now <= CLOSED ? "late" : "open";
}
export const minutesLeft = ({ ends }: Hunt, now: number) => (ends === null ? null : Math.max(0, Math.floor((ends - now) / 60_000)));

export interface FlareStats {
  calls: number;
  answers: number;
  quests: { game: string; quest: number; calls: number }[];
}

/** The list with this one in it: in its old place, or first. */
const putIn = <T extends { id: string }>(all: T[], one: T) => (all.some(({ id }) => id === one.id) ? all.map((old) => (old.id === one.id ? one : old)) : [one, ...all]);

/** The world's place in WORLDS and the hall's number, from a group like MHPSP003. */
export const whereIs = ({ hall }: Pick<Flare, "hall">) => ({ world: WORLDS.findIndex(({ group }) => hall.startsWith(group)), hall: Number(hall.at(-1)) });

/** All flares that burn now, and all quests with hunters. They arrive by themselves while the page is open. */
export function useFlares() {
  const [flares, setFlares] = useState<Flare[] | null>(null);
  const [hunts, setHunts] = useState<Hunt[] | null>(null);
  const [live, setLive] = useState(false);
  const renew = useRef(() => {});

  useEffect(() => {
    let socket: WebSocket | undefined, timer: ReturnType<typeof setTimeout> | undefined, ping: ReturnType<typeof setInterval> | undefined;
    let tries = 0, answered = true, over = false;

    function connect() {
      clearTimeout(timer);
      const mine = (socket = new WebSocket(`${SERVICE.replace(/^http/, "ws")}/v1/live?game=${GAME}`));
      mine.onopen = () => {
        answered = true;
        ping = setInterval(() => {
          if (!answered) return lost();
          answered = false;
          mine.send("ping");
        }, PING);
      };
      mine.onmessage = ({ data }) => {
        answered = true;
        if (data === "pong") return;
        const message = JSON.parse(data);
        if (message.type === "all") {
          tries = 0;
          setLive(true);
          setFlares(message.calls);
          setHunts(message.hunts ?? []);
        }
        if (message.type === "call") setFlares((now) => putIn(now ?? [], message.call));
        if (message.type === "hunt") setHunts((now) => putIn(now ?? [], message.hunt));
        if (message.type === "hunt-over") setHunts((now) => now?.filter(({ id }) => id !== message.id) ?? null);
        if (message.type === "gone") setFlares((now) => now?.filter(({ id }) => id !== message.id) ?? null);
      };
      mine.onclose = lost;
      function lost() {
        if (over || socket !== mine) return;
        socket = undefined;
        clearInterval(ping);
        mine.onclose = null;
        mine.close();
        setLive(false);
        // Longer each time and never all visitors at once
        timer = setTimeout(connect, Math.min(LONGEST_WAIT, 1000 * 2 ** tries++) * (0.5 + Math.random() / 2));
      }
    }
    const back = () => {
      if (!document.hidden && !socket) connect();
    };
    // A new connection brings the whole list again. The old one may be dead without knowing it
    renew.current = () => {
      const old = socket;
      tries = 0;
      clearInterval(ping);
      if (old) old.onclose = null;
      setLive(false);
      connect();
      old?.close();
    };
    connect();
    addEventListener("online", back);
    document.addEventListener("visibilitychange", back);
    return () => {
      over = true;
      clearTimeout(timer);
      clearInterval(ping);
      socket?.close();
      removeEventListener("online", back);
      document.removeEventListener("visibilitychange", back);
    };
  }, []);

  const refresh = useCallback(() => renew.current(), []);
  return { flares, hunts, live, refresh };
}

/** Tells the hunter who fired it that somebody comes. */
export async function comeTo(id: string): Promise<"told" | "tooLate" | "notTold"> {
  try {
    const answer = await fetch(`${SERVICE}/v1/calls/${id}/coming`, { method: "POST" });
    return answer.ok ? "told" : answer.status === 404 ? "tooLate" : "notTold";
  } catch {
    return "notTold";
  }
}

export function useFlareStats() {
  const [stats, setStats] = useState<FlareStats | null>(null);
  useEffect(() => {
    const stop = new AbortController();
    fetch(`${SERVICE}/v1/stats`, { signal: stop.signal }).then((r) => (r.ok ? r.json() : null)).then(setStats).catch(() => {});
    return () => stop.abort();
  }, []);
  return stats;
}
