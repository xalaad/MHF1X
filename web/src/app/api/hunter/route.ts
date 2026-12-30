import { answer } from "@/lib/api";
import { weaponCrafts } from "@/lib/data/gear";
import { questLines } from "@/lib/data/quests";

/** What a loaded save is compared with, beside the armor. */
export const GET = () => answer({
  weapons: weaponCrafts(),
  quests: questLines().map(({ id, slug, name, counter, level, stars }) => ({ id, slug, name, counter, level, stars })),
});
