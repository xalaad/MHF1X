"use client";

import { kept } from "./kept";
import type { Hunter } from "./save";

interface Profile {
  hunter: Hunter | null;
}

const { write, use } = kept<Profile>("hunter", { hunter: null });

/** The hunter whose save was loaded, if any. */
export const useHunter = () => use().hunter;
export const keepHunter = (hunter: Hunter | null) => write(hunter && { hunter });
