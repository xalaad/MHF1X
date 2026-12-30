import type { MetadataRoute } from "next";
import { allPieces, allWeapons } from "@/lib/data/gear";
import { itemLines } from "@/lib/data/items";
import { monsterLines } from "@/lib/data/monsters";
import { questLines } from "@/lib/data/quests";
import { CLASSES } from "@/lib/labels";
import { ALL, HUNTER } from "@/lib/pages";
import { monsterPicture, weaponPath } from "@/lib/paths";
import { absolute } from "@/lib/site";

export const dynamic = "force-static";

export default function sitemap(): MetadataRoute.Sitemap {
  const pages = ALL.filter((page) => page !== HUNTER).map((page) => page.href);
  const entries: [string, number][] = [
    ["/", 1], ...pages.map((path): [string, number] => [path, 0.9]),
    ...CLASSES.map(({ slug }): [string, number] => [`/weapons/${slug}/`, 0.8]),
    ...monsterLines().map(({ slug }): [string, number] => [`/monsters/${slug}/`, 0.8]),
    ...questLines().map(({ slug }): [string, number] => [`/quests/${slug}/`, 0.7]),
    ...allWeapons().map((weapon): [string, number] => [weaponPath(weapon), 0.6]),
    ...itemLines().map(({ slug }): [string, number] => [`/items/${slug}/`, 0.5]),
    ...allPieces().map(({ slug }): [string, number] => [`/armor/${slug}/`, 0.4]),
  ];
  const pictures = new Map(monsterLines().map(({ slug }) => [`/monsters/${slug}/`, [absolute(monsterPicture(slug, "share"))]]));
  return entries.map(([path, priority]) => ({ url: absolute(path), priority, images: pictures.get(path) }));
}
