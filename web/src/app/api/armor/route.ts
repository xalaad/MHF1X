import { answer } from "@/lib/api";
import { itemLines } from "@/lib/data/items";
import { allPieces, armorSets, skillTrees } from "@/lib/data/gear";

/** All the hunter's builder needs. */
export const GET = () => answer({ pieces: allPieces(), sets: armorSets(), trees: skillTrees(), items: itemLines() });
