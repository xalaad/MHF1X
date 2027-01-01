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

/** A place in the menu with several pages behind it. */
export interface Group {
  name: string;
  about: string;
  icon: IconName;
  pages: Page[];
  /** Each of its pages has a big menu of its own. */
  turns?: boolean;
}

const MONSTERS: Page = { href: "/monsters/", ...texts.monsters, icon: "hunt" };
const QUESTS: Page = { href: "/quests/", ...texts.quests, icon: "plan" };

/** The menu, in its order. It is the same on a phone. */
export const MENU: (Page | Group)[] = [
  MONSTERS,
  QUESTS,
  { ...texts.gear, icon: "sword", turns: true, pages: [
    { href: "/weapons/", ...texts.weapons, icon: "sword" },
    { href: "/armor/", ...texts.armor, icon: "chest" },
    { href: "/items/", ...texts.items, icon: "item" },
  ] },
  { ...texts.town, icon: "town", pages: [
    { href: "/kitchen/", ...texts.kitchen, icon: "town" },
    { href: "/farm/", ...texts.farm, icon: "town" },
    { href: "/gathering-hall/", ...texts.gatheringHall, icon: "town" },
    { href: "/sos/", ...texts.sos, icon: "town" },
  ] },
  { ...texts.mod, icon: "mod", pages: [
    { href: "/patcher/", ...texts.patcher, icon: "mod" },
    { href: "/save-converter/", ...texts.saveConverter, icon: "mod" },
    { href: "/mhx/", ...texts.mhx, icon: "mod" },
    { href: "/features/", ...texts.features, icon: "mod" },
    { href: "/testing/", ...texts.testing, icon: "mod" },
    { href: "/changelog/", ...texts.changelog, icon: "mod" },
    { href: "/roadmap/", ...texts.roadmap, icon: "mod" },
  ] },
];

export const HUNTER: Page = { href: "/hunter/", ...texts.hunter, icon: "head" };

export const ALL = [...MENU.flatMap((entry) => ("pages" in entry ? entry.pages : [entry])), HUNTER];
