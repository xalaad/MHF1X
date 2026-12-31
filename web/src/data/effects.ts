import words from "#locale/effects.json" with { type: "json" };

const texts = words.dataEffects;
export const ALWAYS = texts.always;
// What items do, in numbers. Read from the game's code: the use of items at 0x098DE494 (30 frames are a second),
// charms at 0x088AB000 and 0x088AB180, the blasts of the bombs in the table at 0x09A462E0, what is thrown from
// 0x099ECBB0 with its table at 0x09A41CE8, and whetstones at 0x098F84D4.
export interface Effect {
  name: string;
  value: string;
  note?: string;
}

const heal = (n: number, note?: string): Effect => ({ name: texts.health, value: `+${n}`, note });
const stamina = (n: number): Effect => ({ name: texts.stamina, value: `+${n}` });
const most = (n: number): Effect => ({ name: texts.maximumHealth, value: `+${n}` });
const attack = (n: number, note?: string): Effect => ({ name: texts.attack, value: `+${n}`, note });
const defense = (n: number, note?: string): Effect => ({ name: texts.defense, value: `+${n}`, note });
const lasts = (value: string): Effect => ({ name: texts.lasts, value });
const cure = (value = texts.always): Effect => ({ name: texts.curesPoison, value });
const CARRIED = texts.whileItIsInYour;
const bomb = (damage: number, felyne?: number): Effect[] => [
  { name: texts.damage, value: String(damage) },
  { name: texts.withBomber, value: String(damage * 1.5), note: texts.theArmorSkill15 },
  ...(felyne ? [{ name: texts.withFelyneGunpowder, value: String(felyne), note: texts.theKitchenSkillMakesIt }] : []),
];
const BY_HAND: Effect = { name: texts.withThrowingSkillUp, value: "×1.5", note: texts.theArmorSkillItFlies };
/** What is thrown and hits. Felyne Throw doubles the damage, not the ailment. */
const knife = (damage: number, ailment?: string): Effect[] => [
  { name: texts.damage, value: String(damage) },
  ...(ailment ? [{ name: ailment, value: "+50", note: texts.eachHitUntilTheMonsters }] : []),
  { name: texts.withFelyneThrow, value: String(damage * 2), note: texts.theKitchenSkillDamage2 },
  BY_HAND,
];
const harmless: Effect = { name: texts.damage, value: texts.none };
const after = (value: string, note?: string): Effect => ({ name: texts.goesOffAfter, value, note });
const sharpen = (n: number): Effect => ({ name: texts.sharpness, value: `+${n}` });

export const EFFECTS: Record<number, Effect[]> = {
  7: [heal(30)], 8: [heal(50)], 26: [heal(10), cure()], 131: [heal(20)], 178: [heal(20)], 553: [heal(30)],
  9: [most(10)], 10: [most(20)], 27: [{ name: texts.health, value: texts.fullUpTo150 }],
  28: [{ name: texts.health, value: texts.fullUpTo150 }, { name: texts.stamina, value: texts.fullUpTo150 }],
  32: [heal(50, texts.forEveryoneInYourArea)],
  11: [cure()], 132: [cure(texts.n1In2)], 197: [{ name: texts.health, value: "−10" }, cure(texts.n1In2)],
  146: [{ name: texts.maximumHealth, value: texts.n10Or10, note: texts.asLuckHasIt }],
  12: [lasts(texts.n5Min)], 13: [stamina(25), lasts(texts.n3Min)], 14: [stamina(50), lasts(texts.n6Min)],
  148: [stamina(25)], 554: [stamina(25)], 38: [stamina(25)], 39: [stamina(50)], 40: [{ name: texts.stamina, value: texts.full }],
  41: [{ name: texts.stamina, value: texts.n25Or25, note: texts.asLuckHasIt }],
  21: [lasts(texts.n10Min)], 22: [lasts(texts.n10Min)], 191: [lasts(texts.n10Min)], 23: [lasts("10 s")],
  15: [attack(3)], 16: [attack(5)], 17: [attack(25), lasts("20 s")], 151: [attack(10), lasts(texts.n3Min)],
  18: [defense(3)], 19: [defense(5)], 20: [defense(25), lasts("20 s")], 152: [defense(20), lasts(texts.n3Min)],
  33: [attack(6, CARRIED)], 34: [attack(9, CARRIED)], 35: [defense(8, CARRIED)], 36: [defense(12, CARRIED)],
  67: [...bomb(20, 30), after("2.5 s")], 68: [...bomb(30), after("2.5 s")], 69: bomb(80, 150), 70: bomb(150),
  46: knife(20), 47: knife(5, texts.poison), 48: knife(5, texts.sleep), 49: knife(5, texts.paralysis), 159: knife(1),
  557: [harmless, { name: texts.tranquilizer, value: "+80", note: texts.eachHitUntilTheMonsters }, BY_HAND],
  51: [harmless, BY_HAND], 56: [harmless, BY_HAND], 57: [harmless, BY_HAND],
  52: [harmless, after("0.4 s", texts.n03SWithThrowing), BY_HAND], 53: [harmless, after("0.5 s"), BY_HAND],
  58: [harmless, { name: texts.poison, value: "+10", note: texts.forAMonsterInThe }, BY_HAND],
  122: [sharpen(150)], 162: [sharpen(200)], 177: [sharpen(150)], 556: [sharpen(100)],
};
