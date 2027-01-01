import type { Metadata } from "next";
import patch from "@/data/patch.json";

export const NAME = "MHF1X";
export const GAME = "Monster Hunter Freedom";
export const AUTHOR = "Alaa El-Daour";
export const SOURCE = "https://github.com/xalaad/MHF1X";
/** The mod for Freedom Unite that gave the idea for this one. */
export const WHETSTONE = "https://whetstone.vallode.com/";
/** How the saves of the game are locked. */
export const SAVE_TOOLS = "https://github.com/svanheulen/mhef";
export const VERSION = patch.version;
export const PATCH_SIZE = patch.size;
export const SITE_URL = process.env.NEXT_PUBLIC_SITE_URL ?? "http://localhost:3000";

/** The address of a file in public/. next/link adds the base path itself, plain addresses don't. */
export const asset = (path: string) => `${process.env.NEXT_PUBLIC_BASE_PATH ?? ""}${path}`;

/** The full address of a page or file. Pages end in a slash. */
export const absolute = (path: string) => SITE_URL + path;

const MOST = 160; // characters of a description that search engines show

/** Cut at the end of a sentence if enough is left, or else between two words. */
export function clip(text: string) {
  if (text.length <= MOST) return text;
  const start = text.slice(0, MOST);
  const sentence = start.lastIndexOf(". ");
  return sentence > MOST / 2 ? start.slice(0, sentence + 1) : `${start.slice(0, start.lastIndexOf(" ")).replace(/[,:;]$/, "")}…`;
}

interface Page {
  title: string;
  description: string;
  path: string;
  image?: string;
}

export function pageMetadata({ title, description, path, image = "/game/share.jpg" }: Page): Metadata {
  const url = absolute(path);
  description = clip(description);
  return {
    title,
    description,
    alternates: { canonical: url },
    openGraph: {
      type: "website", siteName: NAME, title, description, url,
      images: [{ url: absolute(image), width: 1200, height: 630, alt: title }],
    },
    twitter: { card: "summary_large_image", title, description, images: [absolute(image)] },
  };
}
