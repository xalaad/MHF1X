import type { IconName } from "@/components/icons";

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
  { href: "/monsters/", name: "Monsters", about: "Hitzones in 3D, ailments and drops", icon: "hunt", all: "All monsters" },
  { href: "/quests/", name: "Quests", about: "Rewards, maps and gathering points", icon: "plan", all: "The quest board" },
  { href: "/weapons/", name: "Weapons", about: "Every upgrade path with its materials", icon: "sword", all: "All weapons" },
  { href: "/armor/", name: "Armor", about: "Dress a hunter, find sets by skill", icon: "chest", all: "Dress a hunter" },
  { href: "/items/", name: "Items", about: "Where to get them, what they make", icon: "item", all: "All items" },
];

/** Those that share one place in the menu. */
export const MORE: { name: string; about: string; icon: IconName; pages: Page[] }[] = [
  { name: "Town", about: "Before the hunt: eat, harvest and meet others", icon: "town", pages: [
    { href: "/kitchen/", name: "Kitchen", about: "What a meal does, and the Felyne skills", icon: "town" },
    { href: "/farm/", name: "Farm", about: "Everything from one box", icon: "town" },
    { href: "/gathering-hall/", name: "Gathering Hall", about: "Playing online together", icon: "town" },
  ] },
  { name: "Mod", about: "MHF1X itself, and what plays it online", icon: "mod", pages: [
    { href: "/patcher/", name: "Patcher", about: "Put the mod into your own ISO", icon: "mod" },
    { href: "/mhx/", name: "MHX Connect", about: "Play together, on Android and Windows", icon: "mod" },
    { href: "/features/", name: "Features", about: "What changes in the game", icon: "mod" },
    { href: "/changelog/", name: "Changelog", about: "What is new in every version", icon: "mod" },
  ] },
];

export const HUNTER: Page = { href: "/hunter/", name: "Hunter", about: "Your save, your wishlist and the best quests for it", icon: "head" };

export const ALL = [...PAGES, HUNTER, ...MORE.flatMap((group) => group.pages)];
