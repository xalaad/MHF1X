"use client";

import { useEffect, useState } from "react";
import { asset } from "./site";

const SLOW = 150; // ms: a placeholder for less than that would only flicker

export interface Answer<Data> {
  data: Data | null;
  failed: boolean;
  /** It takes long enough to show a placeholder. */
  slow: boolean;
  again: () => void;
}

/** Asks the site's own API. No path, no question. What was there stays until the next answer has come. */
export function useAnswer<Data>(path: string | null): Answer<Data> {
  const [state, setState] = useState<{ data: Data | null; failed: boolean; slow: boolean }>({ data: null, failed: false, slow: false });
  const [tries, setTries] = useState(0);

  useEffect(() => {
    if (!path) {
      setState({ data: null, failed: false, slow: false });
      return;
    }
    const stop = new AbortController();
    const wait = setTimeout(() => setState((now) => ({ ...now, slow: true })), SLOW);
    fetch(asset(`${path}${path.includes("?") ? "&" : "?"}build=${process.env.BUILD}`), { signal: stop.signal })
      .then((r) => (r.ok ? r.json() : Promise.reject(new Error(String(r.status)))))
      .then((data: Data) => setState({ data, failed: false, slow: false }))
      .catch(() => !stop.signal.aborted && setState({ data: null, failed: true, slow: false }))
      .finally(() => clearTimeout(wait));
    return () => {
      clearTimeout(wait);
      stop.abort();
    };
  }, [path, tries]);

  return { ...state, again: () => setTries(tries + 1) };
}
