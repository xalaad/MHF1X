// The addresses of the game's pictures and models in public/game, and of the gear's pages. For server and browser.
import { classSlug } from "./labels";
import type { Gender, Part } from "./types";

export const weaponPath = (weapon: { class: string; slug: string }) => `/weapons/${classSlug(weapon.class)}/${weapon.slug}/`;
export const weaponPicture = (model: number) => `/game/weapons/${model}-small.webp`;
export const weaponModel = (model: number) => `/game/weapons/${model}-model`;

export const armorPicture = (gender: Gender, part: Part, look: number) => `/game/armor/${gender}-${part}-${look}-small.webp`;
export const armorModel = (gender: Gender, part: Part | "face", look: number) => `/game/armor/${gender}-${part}-${look}-model`;

export const setPicture = (set: string, gender: Gender) => `/game/sets/${set}-${gender}.webp`;

/** A hunter in leather, 1.8 m tall, to stand beside other things. */
export const HUNTER = [armorModel("male", "face", 2), ...([["head", 15], ["chest", 6], ["arms", 6], ["waist", 6], ["legs", 0]] as const)
  .map(([part, look]) => armorModel("male", part, look))];

export const monsterPicture = (slug: string, size: "full" | "small" | "share" | "side" = "full") =>
  `/game/monsters/${slug}${{ full: ".webp", small: "-small.webp", share: "-share.jpg", side: "-side.webp" }[size]}`;
export const monsterModel = (slug: string) => `/game/monsters/${slug}-model`;
