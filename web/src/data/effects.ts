// What items do, in numbers. Read from the game's code: the use of items at 0x098DE494 (30 frames are a second),
// charms at 0x088AB000 and 0x088AB180, the blasts of the bombs in the table at 0x09A462E0, what is thrown from
// 0x099ECBB0 with its table at 0x09A41CE8, and whetstones at 0x098F84D4.
export interface Effect {
  name: string;
  value: string;
  note?: string;
}

const heal = (n: number, note?: string): Effect => ({ name: "Health", value: `+${n}`, note });
const stamina = (n: number): Effect => ({ name: "Stamina", value: `+${n}` });
const most = (n: number): Effect => ({ name: "Maximum health", value: `+${n}` });
const attack = (n: number, note?: string): Effect => ({ name: "Attack", value: `+${n}`, note });
const defense = (n: number, note?: string): Effect => ({ name: "Defense", value: `+${n}`, note });
const lasts = (value: string): Effect => ({ name: "Lasts", value });
const cure = (value = "Always"): Effect => ({ name: "Cures poison", value });
const CARRIED = "while it is in your pouch";
const bomb = (damage: number, felyne?: number): Effect[] => [
  { name: "Damage", value: String(damage) },
  { name: "With Bomber", value: String(damage * 1.5), note: "the armor skill, ×1.5" },
  ...(felyne ? [{ name: "With Felyne Gunpowder", value: String(felyne), note: "the kitchen skill makes it the + bomb" }] : []),
];
const BY_HAND: Effect = { name: "With Throwing Skill Up", value: "×1.5", note: "the armor skill: it flies faster and farther" };
/** What is thrown and hits. Felyne Throw doubles the damage, not the ailment. */
const knife = (damage: number, ailment?: string): Effect[] => [
  { name: "Damage", value: String(damage) },
  ...(ailment ? [{ name: ailment, value: "+50", note: "each hit, until the monster's limit is full" }] : []),
  { name: "With Felyne Throw", value: String(damage * 2), note: "the kitchen skill, damage ×2" },
  BY_HAND,
];
const harmless: Effect = { name: "Damage", value: "None" };
const after = (value: string, note?: string): Effect => ({ name: "Goes off after", value, note });
const sharpen = (n: number): Effect => ({ name: "Sharpness", value: `+${n}` });

export const EFFECTS: Record<number, Effect[]> = {
  7: [heal(30)], 8: [heal(50)], 26: [heal(10), cure()], 131: [heal(20)], 178: [heal(20)], 553: [heal(30)],
  9: [most(10)], 10: [most(20)], 27: [{ name: "Health", value: "Full, up to 150" }],
  28: [{ name: "Health", value: "Full, up to 150" }, { name: "Stamina", value: "Full, up to 150" }],
  32: [heal(50, "for everyone in your area")],
  11: [cure()], 132: [cure("1 in 2")], 197: [{ name: "Health", value: "−10" }, cure("1 in 2")],
  146: [{ name: "Maximum health", value: "+10 or −10", note: "as luck has it" }],
  12: [lasts("5 min")], 13: [stamina(25), lasts("3 min")], 14: [stamina(50), lasts("6 min")],
  148: [stamina(25)], 554: [stamina(25)], 38: [stamina(25)], 39: [stamina(50)], 40: [{ name: "Stamina", value: "Full" }],
  41: [{ name: "Stamina", value: "+25 or −25", note: "as luck has it" }],
  21: [lasts("10 min")], 22: [lasts("10 min")], 191: [lasts("10 min")], 23: [lasts("10 s")],
  15: [attack(3)], 16: [attack(5)], 17: [attack(25), lasts("20 s")], 151: [attack(10), lasts("3 min")],
  18: [defense(3)], 19: [defense(5)], 20: [defense(25), lasts("20 s")], 152: [defense(20), lasts("3 min")],
  33: [attack(6, CARRIED)], 34: [attack(9, CARRIED)], 35: [defense(8, CARRIED)], 36: [defense(12, CARRIED)],
  67: [...bomb(20, 30), after("2.5 s")], 68: [...bomb(30), after("2.5 s")], 69: bomb(80, 150), 70: bomb(150),
  46: knife(20), 47: knife(5, "Poison"), 48: knife(5, "Sleep"), 49: knife(5, "Paralysis"), 159: knife(1),
  557: [harmless, { name: "Tranquilizer", value: "+80", note: "each hit, until the monster's limit is full" }, BY_HAND],
  51: [harmless, BY_HAND], 56: [harmless, BY_HAND], 57: [harmless, BY_HAND],
  52: [harmless, after("0.4 s", "0.3 s with Throwing Skill Up"), BY_HAND], 53: [harmless, after("0.5 s"), BY_HAND],
  58: [harmless, { name: "Poison", value: "+10", note: "for a monster in the cloud" }, BY_HAND],
  122: [sharpen(150)], 162: [sharpen(200)], 177: [sharpen(150)], 556: [sharpen(100)],
};
