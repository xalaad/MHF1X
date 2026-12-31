"use client";

import Link from "next/link";
import { useMemo, useRef, useState } from "react";
import { FELYNE_SKILLS } from "@/data/felyne-skills";
import { useHunter } from "@/lib/hunter";
import { bestMeal, chanceOf, type Chef, commentOn, effectOf, felyneName, GROUPS, LEVELS, moveFood, rarityOf, skillChances, skillsOf, tasteName } from "@/lib/kitchen";
import { signed } from "@/lib/labels";
import type { Kitchen } from "@/lib/types";
import { FelyneSkills } from "./felyne-skills";
import { CatMark, FoodMark } from "./food-mark";
import { hint } from "./hint";
import { Icon } from "./icons";
import { Pick } from "./pick";
import words from "#locale/town.json" with { type: "json" };
import { countOf, fillIn } from "@/lib/text";
import { richText } from "@/lib/rich-text";

const texts = words.kitchenTable;

const MOST = 5;
const NO_SKILL = "";
const SHORT: Record<string, string> = { Health: "HP", Stamina: "ST", Attack: "ATK", Defense: "DEF" };
const percent = (chance: number) => (chance > 0 && chance < 0.005 ? "<1%" : `${Math.round(100 * chance)}%`);
const colour = (chance: number) => (chance >= 0.25 ? "text-jade" : chance >= 0.1 ? "text-bone" : chance >= 0.05 ? "text-much" : chance > 0 ? "text-most" : "text-dust");

/** The kitchen on one screen: today's menu, the cats that cook it, and at the side the forecast, which follows every food one points at. */
export function KitchenTable({ kitchen }: { kitchen: Kitchen }) {
  const own = useHunter()?.cats ?? [];
  const [tried, setTried] = useState<Chef[] | null>(null);
  const [crew, setCrew] = useState(MOST); // how many cook, while no cat is known
  const [table, setTable] = useState<{ cooks: number; foods: number[] }>({ cooks: MOST, foods: [] });
  const [over, setOver] = useState<number | null>(null); // the food that is pointed at
  const [wanted, setWanted] = useState(NO_SKILL);
  const cats = tried ?? own;
  const cooks = cats.length || crew;
  const menu = kitchen.foods[cooks - 1];
  const groups = kitchen.groups[cooks - 1];
  // Chosen with another number of cats, the foods are now others of the same kind
  const meal = table.cooks === cooks ? table.foods : [...new Set(table.foods.map((food) => moveFood(kitchen, food, table.cooks, cooks)))];
  const setMeal = (foods: number[]) => { setTable({ cooks, foods }); setOver(null); };
  const skill = wanted === NO_SKILL ? null : Number(wanted);
  const top = useRef<HTMLDivElement>(null);
  const short = (id: number) => felyneName(kitchen, id);
  const tellsMore = (id: number) => hint(() => <><strong className={`rarity-${rarityOf(kitchen, id)} text-(--rare)`}>{short(id)}</strong><p>{FELYNE_SKILLS[id].text}</p></>);
  const names = useMemo(() => Object.keys(kitchen.skills).map((value) => ({ value, label: felyneName(kitchen, Number(value)) })).sort((a, b) => a.label.localeCompare(b.label)), [kitchen]);

  /** The table with one more food. A third takes the place of the second. */
  const withFood = (food: number) => (meal.includes(food) ? meal : [...meal.slice(0, 1), food]);
  const shown = over === null ? meal : withFood(over);
  const [first, second] = shown.map((food) => groups[food]);
  const full = shown.length === 2;
  const effects = full ? effectOf(kitchen, cooks, first, second) : [];
  // One food alone counts like twice the same kind
  const forecast = (foods: number[]) => skillChances(kitchen, cats, groups[foods[0]], groups[foods[1] ?? foods[0]]);
  const { any, skills } = shown.length ? forecast(shown) : { any: 0, skills: [] };
  const known = [...new Set(cats.flatMap((cat) => skillsOf(kitchen, cat.set, cat.level).map((s) => s.id)))]
    .map((id) => ({ id, chance: skills.find((s) => s.id === id)?.chance ?? 0 })).sort((a, b) => b.chance - a.chance || short(a.id).localeCompare(short(b.id)));
  const best = bestMeal(kitchen, cats, skill);
  /** The cats that know the wanted skill, by how often they bring it. */
  const kinds = skill === null ? [] : kitchen.sets.flatMap((_, set) => {
    const share = skillsOf(kitchen, set, 1).find((s) => s.id === skill)?.weight;
    return share ? [{ set, share }] : [];
  }).sort((a, b) => b.share - a.share);

  /** What a food adds, on its tile: the chance of the wanted skill, or without cats the effect. */
  function promise(food: number) {
    if (!cats.length) return meal.length ? effectOf(kitchen, cooks, groups[meal[0]], groups[food]).map(({ stat, amount }) => `${SHORT[stat] ?? stat} ${signed(amount)}`).join(" ") : "";
    const found = forecast(withFood(food));
    return percent(skill === null ? found.any : found.skills.find((s) => s.id === skill)?.chance ?? 0);
  }
  /** A cat with this set of skills that likes what is on the table, or else the first food of the menu. */
  function catWith(set: number): Chef {
    const likes = (taste: number) => (meal.length ? meal : [0]).reduce((sum, food) => sum + kitchen.tastes[taste][groups[food]], 0);
    return { set, taste: kitchen.tastes.reduce((top, _, i) => (likes(i) > likes(top) ? i : top), 0), level: 1 };
  }
  const change = (at: number, some: Partial<Chef>) => setTried(cats.map((cat, i) => (i === at ? { ...cat, ...some } : cat)));

  return (
    <>
    <div ref={top} className="grid scroll-mt-20 gap-3 md:grid-cols-2 xl:grid-cols-[1.45fr_1.1fr_17rem]">
      <section className="panel md:max-xl:col-span-2" aria-label={texts.theMeal}>
        <h2 className="bar-title flex min-h-9 items-center justify-between gap-3">{texts.todaysMenu}<span className="text-base font-normal">{fillIn(texts.catsAtWorkMore, { cats: countOf(texts.nCats, cooks), more: cooks < MOST && texts.moreCatsCookFinerFood })}</span></h2>
        <div className="grid grid-cols-3 gap-1 p-2 sm:grid-cols-5" onPointerLeave={() => setOver(null)}>
          {menu.map((name, food) => (
            <button key={food} type="button" className="food" aria-pressed={meal.includes(food)} title={GROUPS[groups[food]]}
              onPointerEnter={(e) => e.pointerType === "mouse" && setOver(food)} onFocus={(e) => e.currentTarget.matches(":focus-visible") && setOver(food)} onBlur={() => setOver(null)}
              onClick={() => setMeal(meal.includes(food) ? meal.filter((f) => f !== food) : withFood(food))}>
              <FoodMark group={groups[food]} className="size-8" /><strong className="px-0.5 text-center">{name}</strong><span className="numbers text-sm text-note">{promise(food)}</span>
            </button>
          ))}
        </div>
        <div className="table-top flex items-center gap-3 px-3 py-1.5">
          {[0, 1].map((at) => (
            <button key={at} type="button" className="plate" disabled={meal[at] === undefined} aria-label={meal[at] === undefined ? fillIn(texts.plateNEmpty, { n: at + 1 }) : fillIn(texts.takeMenuOffTheTable, { menu: menu[meal[at]] })} onClick={() => setMeal(meal.filter((_, i) => i !== at))}>
              {shown[at] !== undefined && <span key={shown[at]} className={`served ${meal[at] === shown[at] ? "" : "opacity-50"}`}><FoodMark group={groups[shown[at]]} className="size-10" /></span>}
            </button>
          ))}
          <div className="min-w-0 flex-1 leading-tight">
            <p className="font-bold">{shown.length ? shown.map((food) => menu[food]).join(" + ") : texts.chooseTwoFoods}</p>
            {full ? <p>“{commentOn(kitchen, cooks, first, second)}”</p> : shown.length > 0 && <p>{texts.andOneMore}</p>}
          </div>
        </div>
        <div className="grid gap-2 p-2 sm:grid-cols-2">
          <Pick label={texts.felyneSkillIWant} value={wanted} onChange={setWanted} options={[{ value: NO_SKILL, label: texts.anyFelyneSkill }, ...names]} />
          {cats.length > 0 ? (
            <button type="button" className="button px-2! py-1! leading-tight" disabled={best.chance <= 0} onClick={() => setMeal([best.first, best.second])}>
              {best.chance > 0 ? `${menu[best.first]} + ${menu[best.second]}, ${percent(best.chance)}` : texts.noneOfTheseCatsKnows}
            </button>
          ) : skill === null ? <p className="self-center text-base leading-tight text-dust">{texts.chooseASkillToSee}</p>
            : <button type="button" className="button px-2!" onClick={() => setTried(Array.from({ length: MOST }, (_, i) => catWith(kinds[i % kinds.length].set)))}>{texts.tryFiveCatsThatKnow}</button>}
        </div>
        {skill !== null && <p className={`rarity-${rarityOf(kitchen, skill)} px-3 pb-2`}><strong className="text-(--rare)">{short(skill)}:</strong> {FELYNE_SKILLS[skill].text}</p>}
      </section>

      <section className="panel max-xl:order-last" aria-label={texts.theCats}>
        <h2 className="bar-title flex min-h-9 items-center justify-between gap-3">
          {tried ? texts.catsYouTry : own.length ? texts.yourCatsAtWork : texts.catsAtWork}
          {tried ? <button type="button" className="min-h-9 text-base text-note underline" onClick={() => setTried(null)}>{own.length ? texts.backToYourCats : texts.sendAllHome}</button>
            : !own.length && <Link href="/hunter/" className="inline-flex min-h-9 items-center text-base text-note underline">{texts.loadYoursFromASave}</Link>}
        </h2>
        {!cats.length && (
          <div className="p-3">
            <div className="flex items-center justify-between gap-2">
              <span className="flex">{LEVELS.slice(0, MOST).map((n) => <button key={n} type="button" className={`tool ${n <= crew ? "" : "opacity-25"}`} aria-label={countOf(texts.nCats, n)} aria-pressed={n === crew} onClick={() => setCrew(n)}><CatMark fur={n} /></button>)}</span>
              <strong className="numbers text-note">{countOf(texts.nCats, crew)}</strong>
            </div>
            <p className="mt-2 text-dust">{texts.theMenuAndWhatIt}</p>
          </div>
        )}
        <ul>
          {cats.map((cat, at) => {
            const likes = shown.length ? chanceOf(kitchen, cat, first, second ?? first) : 0;
            return (
              <li key={at} className="flex items-center gap-2 border-b border-weave-light px-2 py-1 leading-tight">
                <CatMark fur={cat.set} className={`size-9 shrink-0 ${shown.length && !likes ? "opacity-35" : ""}`} />
                <div className="min-w-0 flex-1">
                  {tried ? (
                    <div className="mb-0.5 flex gap-1">
                      <Pick label={texts.likes} className="min-w-0 flex-1" value={String(cat.taste)} onChange={(taste) => change(at, { taste: Number(taste) })} options={kitchen.tastes.map((_, taste) => ({ value: String(taste), label: tasteName(kitchen, taste) }))} />
                      <Pick label={texts.level} className="w-23" value={String(cat.level)} onChange={(level) => change(at, { level: Number(level) })} options={LEVELS.map((n) => ({ value: String(n), label: fillIn(texts.lvN, { n }) }))} />
                    </div>
                  ) : <p className="flex justify-between gap-2"><span>{fillIn(texts.likesTastename, { tasteName: tasteName(kitchen, cat.taste) })}</span><span className="numbers shrink-0 text-dust">{fillIn(texts.lvLevel, { level: cat.level })}</span></p>}
                  <p className="numbers flex flex-wrap gap-x-2.5 text-sm leading-tight text-dust">
                    {skillsOf(kitchen, cat.set, cat.level).map(({ id, weight }) => <span key={id} className={`rarity-${rarityOf(kitchen, id)} ${id === skill ? "font-bold underline underline-offset-3" : ""}`} {...tellsMore(id)}><span className="text-(--rare)">{short(id)}</span> {weight}%</span>)}
                  </p>
                </div>
                {tried && <button type="button" className="tool" aria-label={fillIn(texts.sendCatNHome, { n: at + 1 })} onClick={() => setTried(cats.length > 1 ? cats.filter((_, i) => i !== at) : null)}><Icon name="close" className="size-4" /></button>}
              </li>
            );
          })}
        </ul>
        {kinds.length > 0 && cats.length < MOST && (
          <div className="p-2" role="group" aria-label={texts.catsThatKnowThisSkill}>
            <h3 className="mb-1 text-base text-note">{fillIn(texts.addACatThatKnows, { short: short(skill!) })}</h3>
            <div className="grid max-h-60 gap-1 overflow-y-auto">
              {kinds.map(({ set, share }) => (
                <button key={set} type="button" className="choice m-0! flex items-center gap-2 px-2! py-1 text-left leading-tight" onClick={() => setTried([...cats, catWith(set)])}>
                  <CatMark fur={set} className="size-7 shrink-0" />
                  <strong className="numbers w-10 text-note">{share}%</strong>
                  <span className="min-w-0 flex-1 text-sm">{skillsOf(kitchen, set, 1).filter((s) => s.id !== skill).map((s) => short(s.id)).join(", ")}</span>
                  <Icon name="plus" className="size-4 shrink-0" />
                </button>
              ))}
            </div>
          </div>
        )}
      </section>

      <section className="panel" aria-label={texts.mealForecast}>
        <h2 className="bar-title flex min-h-9 items-center">{texts.mealForecast}</h2>
        <div className="min-h-16 px-2 pt-1 leading-tight">
          {effects.map(({ stat, amount }) => <p key={stat} className={`numbers text-xl font-bold ${amount < 0 ? "text-most" : "text-jade"}`}>{stat} {signed(amount)}</p>)}
          {!effects.length && <p className="text-dust">{full ? texts.noEffectOnYou : texts.twoFoodsDecideWhatIt}</p>}
        </div>
        {cats.length > 0 ? (
          <div className="p-1">
            <p className="forecast border-b border-slate font-bold text-note"><span style={{ scale: `${any} 1` }} />{richText(texts.anyFelyneSkillPercent, { strong: (inner) => <strong>{inner}</strong>, percent: percent(any) })}</p>
            <ul>
              {known.map(({ id, chance }) => (
                <li key={id} className={`forecast rarity-${rarityOf(kitchen, id)} ${colour(chance)} ${id === skill ? "wanted" : ""}`} {...tellsMore(id)}><span style={{ scale: `${chance} 1` }} /><em className="text-(--rare) not-italic">{short(id)}</em><strong>{percent(chance)}</strong></li>
              ))}
            </ul>
          </div>
        ) : <p className="border-t border-slate p-2 text-dust">{texts.withCatsTheChanceOf}</p>}
        <p className="sr-only" role="status">{meal.length === 2 && cats.length ? fillIn(texts.anyFelyneSkillPercent2, { percent: percent(forecast(meal).any) }) : ""}</p>
      </section>
    </div>
    <FelyneSkills kitchen={kitchen} wanted={skill} onWant={(id) => { setWanted(String(id)); top.current?.scrollIntoView({ block: "start" }); }} />
    </>
  );
}
