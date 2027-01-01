import type { IconName } from "@/components/icons";
import texts from "#locale/menu.json" with { type: "json" };

export interface Page {
  href: string;
  name: string;
  about: string;
  icon: IconName;
  /** On the button in the menu. */
  all?: string;
}

/** The pages in the menu, in their order. */
export const PAGES: Page[] = [
  { href: "/monsters/", ...texts.monsters, icon: "hunt" },
  { href: "/quests/", ...texts.quests, icon: "plan" },
  { href: "/weapons/", ...texts.weapons, icon: "sword" },
  { href: "/armor/", ...texts.armor, icon: "chest" },
  { href: "/items/", ...texts.items, icon: "item" },
];

/** Those that share one place in the menu. */
export const MORE: { name: string; about: string; icon: IconName; pages: Page[] }[] = [
  { ...texts.town, icon: "town", pages: [
    { href: "/kitchen/", ...texts.kitchen, icon: "town" },
    { href: "/farm/", ...texts.farm, icon: "town" },
    { href: "/gathering-hall/", ...texts.gatheringHall, icon: "town" },
    { href: "/sos/", ...texts.sos, icon: "town" },
  ] },
  { ...texts.mod, icon: "mod", pages: [
    { href: "/patcher/", ...texts.patcher, icon: "mod" },
    { href: "/mhx/", ...texts.mhx, icon: "mod" },
    { href: "/features/", ...texts.features, icon: "mod" },
    { href: "/changelog/", ...texts.changelog, icon: "mod" },
  ] },
];

export const HUNTER: Page = { href: "/hunter/", ...texts.hunter, icon: "head" };

export const ALL = [...PAGES, HUNTER, ...MORE.flatMap((group) => group.pages)];
