"use client";

import { useEffect, useMemo, useRef, useState } from "react";
import { addUp, fits, type Outfit, rarityOf, takeOff, type Wish } from "@/lib/armor";
import type { ArmorSet } from "@/lib/data/gear";
import { useHunter } from "@/lib/hunter";
import { PART_ORDER, PARTS } from "@/lib/labels";
import { armorPicture, setPicture } from "@/lib/paths";
import type { Goal } from "@/lib/plan";
import { asset } from "@/lib/site";
import type { Gender, Hunter, ItemName, Part, Piece, Tree } from "@/lib/types";
import { useAnswer } from "@/lib/use-answer";
import { ArmorTotals } from "./armor-totals";
import { hint } from "./hint";
import { HunterView } from "./hunter-view";
import { Icon } from "./icons";
import { Facts, OutfitNeeds, PiecesHint, wornOf } from "./piece-card";
import { PiecePicker, SetPicker } from "./piece-picker";
import { GearPicture } from "./picture";
import { PlanButton } from "./plan-button";
import { RarityMark } from "./rarity";
import { SkillSearch } from "./skill-search";
import { Failed, ListShimmer } from "./states";
import words from "#locale/armor.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.armorBuilder;

export interface Wardrobe {
  pieces: Piece[];
  sets: ArmorSet[];
  trees: Tree[];
  items: ItemName[];
}

const HAIR = 9;
const PLAIN_SET = "leather"; // the beginning of its slug
const FIRST_SET = "rathalos-blademaster";
const MODES = { set: texts.wholeSets, piece: texts.pieceByPiece, skill: texts.mixBySkill };

export const lookOf = (piece: Piece, gender: Gender) => {
  const look = piece.looks[gender === "male" ? 0 : 1];
  return look ? armorPicture(gender, piece.part, look) : null;
};

export function ArmorBuilder() {
  const { data, failed, again } = useAnswer<Wardrobe>("/api/armor/");
  if (failed) return <div className="panel"><Failed again={again} /></div>;
  if (!data) return <div className="panel min-h-[40rem]"><ListShimmer lines={10} picture /></div>;
  return <Builder wardrobe={data} />;
}

/** The dressing room: everything chosen here is also in the address, so a set can be shared as a link. */
function Builder({ wardrobe: { pieces, sets, trees, items: list } }: { wardrobe: Wardrobe }) {
  const items = useMemo(() => new Map(list.map((item) => [item.id, item])), [list]);
  const mine = useHunter();
  const picker = useRef<HTMLDivElement>(null);
  const byId = useMemo(() => new Map(pieces.map((piece) => [piece.id, piece])), [pieces]);
  const outfitOf = (ids: number[]): Outfit => Object.fromEntries(ids.flatMap((id) => { const p = byId.get(id); return p ? [[p.part, p]] : []; }));
  const leather = useMemo(() => outfitOf(sets.find((s) => s.slug.startsWith(PLAIN_SET))!.pieces), [byId]);
  const [start] = useState(() => new URLSearchParams(location.search));
  const [gender, setGender] = useState<Gender>(start.get("hunter")?.includes("female") ? "female" : "male");
  const [hunter, setHunter] = useState<Hunter>(start.get("hunter")?.includes("gunner") ? "gunner" : "blademaster");
  const [hair, setHair] = useState(1);
  const [outfit, setOutfit] = useState<Outfit>(() => (start.has("wear") ? outfitOf(start.get("wear")!.split("-").map(Number)) : outfitOf(sets.find((s) => s.slug === FIRST_SET)?.pieces ?? [])));
  const [part, setPart] = useState<Part>("chest");
  const [wanted, setWanted] = useState<Wish | null>(() => {
    const tree = trees.find((t) => t.slug === start.get("skill"));
    const skill = tree?.skills.filter((s) => s.points > 0).sort((a, b) => a.points - b.points)[0];
    return tree && skill ? { tree: tree.id, points: skill.points } : null;
  });
  const [mode, setMode] = useState<keyof typeof MODES>(wanted ? "skill" : start.has("wear") ? "piece" : "set");
  const totals = useMemo(() => addUp(outfit, trees), [outfit, trees]);
  const usable = useMemo(() => pieces.filter((piece) => fits(piece, hunter, gender)), [pieces, hunter, gender]);
  const chosen = wornOf(outfit);
  const wear = chosen.map((piece) => piece.id).join("-");
  const worn = sets.find((set) => set.pieces.length === chosen.length && set.pieces.every((id) => chosen.some((piece) => piece.id === id)));
  const query = `?hunter=${gender}-${hunter}&wear=${wear}`;

  useEffect(() => history.replaceState(null, "", `${location.pathname}${query}${location.hash}`), [query]);

  /** What the new hunter can't wear is taken off. */
  function become(nextHunter: Hunter, nextGender: Gender) {
    setHunter(nextHunter);
    setGender(nextGender);
    setOutfit(Object.fromEntries(Object.entries(outfit).filter(([, piece]) => fits(piece, nextHunter, nextGender))));
  }

  /** Opens the materials of what is worn there, and the list beside it. On phones the page goes there. */
  function lookAt(name: Part) {
    setPart(name);
    setMode("piece");
    if (!matchMedia("(width >= 48rem)").matches) picker.current!.scrollIntoView({ behavior: "smooth" });
  }

  function dressAs(own: NonNullable<typeof mine>) {
    const wearing = outfitOf(own.armor);
    setGender(own.gender);
    setHunter(own.weapon && own.weapon > 1000 ? "gunner" : "blademaster");
    setOutfit(wearing);
  }

  function surprise() {
    const all = sets.map((set) => set.pieces.flatMap((id) => byId.get(id) ?? []).filter((piece) => fits(piece, hunter, gender))).filter((set) => set.length >= 4);
    setOutfit(Object.fromEntries(all[Math.floor(Math.random() * all.length)].map((piece) => [piece.part, piece])));
  }

  const goal: Goal = {
    key: `armor ${wear}`, name: chosen.length === 1 ? chosen[0].name : fillIn(texts.moreAndNMore, { more: chosen[0]?.name ?? texts.armor, n: chosen.length - 1 }),
    note: texts.armor, path: `/armor/${query}`, picture: chosen[0] ? lookOf(chosen[0], gender) : null,
    needs: chosen.flatMap((piece) => piece.needs.map(([id, count]) => ({ id, count }))),
  };

  return (
    <div className="grid gap-3 md:grid-cols-[1fr_1.1fr] lg:h-[calc(100dvh-8.5rem)] lg:min-h-[34rem] lg:grid-cols-[21rem_1fr_18rem] lg:grid-rows-[minmax(0,1fr)]">
      <div className="panel flex flex-col">
        <div className="relative min-h-0 flex-1">
          <HunterView outfit={outfit} leather={leather} gender={gender} hair={hair} className={`stage glow rarity-${rarityOf(chosen)} h-[44dvh] lg:h-full`}
            poster={worn && <img src={asset(setPicture(worn.slug, gender))} alt="" width={220} height={360} className="h-full w-auto object-contain py-3" />} />
          <div className="absolute top-1 left-1 grid justify-items-start gap-1">
            {mine && <button type="button" className="choice" onClick={() => dressAs(mine)}>{fillIn(texts.asName, { name: mine.name })}</button>}
            <button type="button" className="choice" onClick={surprise}>{texts.surpriseMe}</button>
          </div>
          {!outfit.head?.looks[gender === "male" ? 0 : 1] && (
            <button type="button" className="choice absolute top-1 right-1" onClick={() => setHair((hair % HAIR) + 1)}>{texts.hair}</button>
          )}
        </div>
        <div className="grid grid-cols-2 [&_.choice]:px-1">
          {(["male", "female"] as const).map((g) => <button key={g} type="button" className="choice m-0!" aria-pressed={g === gender} onClick={() => become(hunter, g)}>{g === "male" ? texts.male : texts.female}</button>)}
          {(["blademaster", "gunner"] as const).map((h) => <button key={h} type="button" className="choice m-0!" aria-pressed={h === hunter} onClick={() => become(h, gender)}>{h === "gunner" ? texts.gunner : texts.blademaster}</button>)}
        </div>
        <ul>
          {PART_ORDER.map((name) => {
            const piece = outfit[name];
            return (
              <li key={name} className="flex border-b border-weave-light">
                <button type="button" aria-pressed={mode === "piece" && name === part} onClick={() => lookAt(name)} className="row min-h-12 py-0.5"
                  {...(piece && hint(() => <PiecesHint name={piece.name} pieces={[piece]} trees={trees} items={items} />))}>
                  <GearPicture src={piece ? lookOf(piece, gender) : null} icon={name} rarity={piece?.rarity} size={40} />
                  <span className="min-w-0 flex-1 leading-tight">
                    <span className={`block ${piece ? "font-bold" : "text-dust"}`}>{piece?.name ?? texts.nothingShownInLeather}</span>
                    <span className="text-base text-dust">{PARTS[name]}{piece && fillIn(texts.defenseDefense, { defense: piece.defense })}</span>
                  </span>
                  {piece && <RarityMark rarity={piece.rarity} />}
                </button>
                {piece && (
                  <button type="button" className="tool" aria-label={fillIn(texts.takeOffName, { name: piece.name })} onClick={() => setOutfit(takeOff(outfit, name))}><Icon name="close" className="size-4" /></button>
                )}
              </li>
            );
          })}
        </ul>
      </div>

      <div ref={picker} className="panel flex min-h-0 min-w-0 scroll-mt-16 flex-col md:max-lg:row-span-2">
        <div className="scroll-row border-b border-slate" role="group" aria-label={texts.howToChoose}>
          {Object.entries(MODES).map(([name, label]) => (
            <button key={name} type="button" aria-pressed={mode === name} className="row w-auto shrink-0 px-4" onClick={() => setMode(name as keyof typeof MODES)}>{label}</button>
          ))}
        </div>
        {mode === "piece" && <PiecePicker key={part} part={part} pieces={usable} trees={trees} items={items} gender={gender} outfit={outfit} onChoose={(piece) => setOutfit({ ...outfit, [part]: piece })} onPart={setPart} />}
        {mode === "set" && <SetPicker sets={sets} byId={byId} trees={trees} items={items} hunter={hunter} gender={gender} outfit={outfit} onChoose={setOutfit} onMix={(skill) => { setWanted(skill); setMode("skill"); }} />}
        {mode === "skill" && <SkillSearch pieces={usable} trees={trees} items={items} gender={gender} first={wanted} onChoose={setOutfit} />}
      </div>

      <div className="panel lg:overflow-y-auto">
        {chosen.length > 0 && (
          <div className={`rarity-${rarityOf(chosen)} worn-title`}>
            <p className="flex items-center justify-between gap-2 text-xl leading-tight font-bold">{worn ? fillIn(texts.nameSet, { name: worn.name }) : chosen.length === 1 ? chosen[0].name : texts.yourOwnMix}<RarityMark rarity={rarityOf(chosen)} /></p>
            <p className="text-base leading-tight text-dust"><Facts pieces={chosen} /></p>
          </div>
        )}
        <ArmorTotals totals={totals} />
        <OutfitNeeds outfit={outfit} items={items} />
        <div className="grid gap-2 pt-3">
          {goal.needs.length > 0 && <PlanButton goal={goal} />}
        </div>
      </div>
    </div>
  );
}

