// What the Felyne skills do. The game has only their names. Throw and Gunpowder are read from its code (0x099ECBB0, 0x09A462E0),
// the rest is what players of this game found out: dualdragonultimus.blogspot.com, "Felyne Kitchen", 2006.
export type SkillKind = "Fight" | "Survive" | "Gather" | "Luck";

export const KINDS: SkillKind[] = ["Fight", "Survive", "Gather", "Luck"];

export const FELYNE_SKILLS: Record<number, { kind: SkillKind; gives: string; text: string }> = {
  171: { kind: "Luck", gives: "Better chance", text: "Good chance of one more carve from a monster's body." },
  172: { kind: "Luck", gives: "Small chance", text: "Small chance of one more carve from a monster's body." },
  173: { kind: "Luck", gives: "Better trades", text: "Better items from the Veggie Elders, and a better chance to get back what a Melynx stole." },
  174: { kind: "Gather", gives: "+1 step", text: "Meat comes off the spit one step better: raw gets rare, rare gets well-done." },
  175: { kind: "Survive", gives: "Heals more", text: "Herbs heal a little more, and Antidote Herbs work better." },
  176: { kind: "Survive", gives: "Stamina ×½", text: "Rolling and sidestepping take half the stamina." },
  177: { kind: "Survive", gives: "Stamina ×¾", text: "Rolling and sidestepping take three quarters of the stamina." },
  178: { kind: "Fight", gives: "Bombs +", text: "Bombs go off like their + version." },
  179: { kind: "Fight", gives: "×1.125", text: "Poison, paralysis and sleep of your weapon build up faster." },
  180: { kind: "Survive", gives: "1 in 4", text: "One hit in four does 30% less damage to you." },
  181: { kind: "Survive", gives: "1 in 8", text: "One hit in eight does 30% less damage to you." },
  182: { kind: "Gather", gives: "Breaks less", text: "Flutes work better and break less often." },
  183: { kind: "Gather", gives: "Breaks less", text: "Pickaxes and Bugnets break less often." },
  184: { kind: "Luck", gives: "More trades", text: "The Veggie Elders trade more often." },
  185: { kind: "Gather", gives: "+10%", text: "Combining succeeds more often." },
  186: { kind: "Gather", gives: "+5%", text: "Combining succeeds more often." },
  187: { kind: "Gather", gives: "Gathering +1", text: "You can gather more from each spot, like with the armor skill." },
  188: { kind: "Fight", gives: "×1.1", text: "Normal S shots of a bowgun do more damage." },
  189: { kind: "Luck", gives: "Most luck", text: "The better chance of more rewards at the end of a quest." },
  190: { kind: "Luck", gives: "More luck", text: "A chance of more rewards at the end of a quest." },
  191: { kind: "Fight", gives: "×1.5", text: "Attack and defense go up while your health is 10 or less." },
  192: { kind: "Fight", gives: "Full attack", text: "Hitting with a bowgun uses its whole attack." },
  193: { kind: "Fight", gives: "Wear ×½", text: "Your blade loses half as much sharpness when it bounces off." },
  194: { kind: "Survive", gives: "Stamina ×½", text: "Running from a monster that has seen you takes half the stamina." },
  195: { kind: "Fight", gives: "×2", text: "Knives and stones do double damage, and all you throw flies farther." },
  196: { kind: "Survive", gives: "No fear", text: "You don't cower when a monster notices you." },
  197: { kind: "Gather", gives: "Stamina ×½", text: "Carrying eggs and Powderstones takes half the stamina." },
  198: { kind: "Gather", gives: "Firm grip", text: "A chance to keep hold of what you carry when you are hit." },
};
