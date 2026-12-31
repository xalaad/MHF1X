// What the Felyne skills do. The game has only their names. Throw and Gunpowder are read from its code (0x099ECBB0, 0x09A462E0),
// the rest is what players of this game found out: dualdragonultimus.blogspot.com, "Felyne Kitchen", 2006.
import texts from "#locale/felyne-skills.json" with { type: "json" };

export type SkillKind = "Fight" | "Survive" | "Gather" | "Luck";

export const KINDS: SkillKind[] = ["Fight", "Survive", "Gather", "Luck"];

const KIND_OF: Record<string, SkillKind> = {
  171: "Luck", 172: "Luck", 173: "Luck", 174: "Gather", 175: "Survive", 176: "Survive", 177: "Survive",
  178: "Fight", 179: "Fight", 180: "Survive", 181: "Survive", 182: "Gather", 183: "Gather", 184: "Luck",
  185: "Gather", 186: "Gather", 187: "Gather", 188: "Fight", 189: "Luck", 190: "Luck", 191: "Fight",
  192: "Fight", 193: "Fight", 194: "Survive", 195: "Fight", 196: "Survive", 197: "Gather", 198: "Gather",
};

export const FELYNE_SKILLS: Record<number, { kind: SkillKind; gives: string; text: string }> =
  Object.fromEntries(Object.entries(texts).map(([id, text]) => [id, { kind: KIND_OF[id], ...text }]));
