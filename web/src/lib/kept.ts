"use client";

import { useSyncExternalStore } from "react";

/** Something that is kept on the visitor's device only, and the same in all open tabs. */
export function kept<Value>(place: string, empty: Value) {
  const listeners = new Set<() => void>();
  let text: string | null = null;
  let value = empty;

  function read(): Value {
    const now = localStorage.getItem(place);
    if (now !== text) {
      text = now;
      try {
        value = now ? { ...empty, ...JSON.parse(now) } : empty;
      } catch {
        value = empty;
      }
    }
    return value;
  }

  function write(next: Value | null) {
    if (next === null) localStorage.removeItem(place);
    else localStorage.setItem(place, JSON.stringify(next));
    listeners.forEach((tell) => tell());
  }

  function listen(tell: () => void) {
    listeners.add(tell);
    addEventListener("storage", tell);
    return () => {
      listeners.delete(tell);
      removeEventListener("storage", tell);
    };
  }

  return { read, write, use: () => useSyncExternalStore(listen, read, () => empty) };
}
