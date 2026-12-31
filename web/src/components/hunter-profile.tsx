"use client";

import Link from "next/link";
import { useEffect, useMemo, useState } from "react";
import { addUp, type Outfit } from "@/lib/armor";
import { useHunter } from "@/lib/hunter";
import { money, PARTS, RANK_ORDER, rankOf, RANKS, term } from "@/lib/labels";
import { weaponPath, weaponPicture } from "@/lib/paths";
import { type Goal, setWishes } from "@/lib/plan";
import { asset } from "@/lib/site";
import type { Hunter, Wish } from "@/lib/save";
import type { Craft, Need, Part, Piece, QuestLine, Rank } from "@/lib/types";
import { useAnswer } from "@/lib/use-answer";
import { Find } from "./find";
import { lookOf, type Wardrobe } from "./armor-builder";
import { NeedList } from "./costs";
import { hint } from "./hint";
import { HuntPlanner } from "./hunt-plan";
import { HunterView } from "./hunter-view";
import { ItemIcon } from "./item-icon";
import { ItemLink } from "./item-link";
import { type Items, PiecesHint, wornOf } from "./piece-card";
import { GearPicture } from "./picture";
import { SaveLoader } from "./save-loader";
import { Failed, ListShimmer } from "./states";
import { type Tab, Tabs } from "./tabs";
import words from "#locale/hunter.json" with { type: "json" };
import { countOf, fillIn, number } from "@/lib/text";
import { richText } from "@/lib/rich-text";

const texts = words.hunterProfile;

interface Guild {
  weapons: Craft[];
  quests: Pick<QuestLine, "id" | "slug" | "name" | "counter" | "level" | "stars">[];
}

interface World extends Guild {
  wardrobe: Wardrobe;
  items: Items;
  weaponOf: Map<number, Craft>;
  pieceOf: Map<number, Piece>;
}

const HAIR = 1;
const COUNTED = RANK_ORDER.filter((rank) => rank !== "event"); // the save doesn't have the events

/** The visitor's own hunter, from their save. Without one, the page still has the wishlist. */
export function HunterProfile() {
  const hunter = useHunter();
  const [wishes, setLoaded] = useState<Wish[] | null>(null);
  const wardrobe = useAnswer<Wardrobe>("/api/armor/");
  const guild = useAnswer<Guild>("/api/hunter/");
  const world = useMemo<World | null>(() => (wardrobe.data && guild.data ? {
    ...guild.data, wardrobe: wardrobe.data, items: new Map(wardrobe.data.items.map((item) => [item.id, item])),
    weaponOf: new Map(guild.data.weapons.map((w) => [w.id, w])), pieceOf: new Map(wardrobe.data.pieces.map((p) => [p.id, p])),
  } : null), [wardrobe.data, guild.data]);

  useEffect(() => {
    if (world && wishes) setWishes(wishes.flatMap((wish) => goalOf(wish, world) ?? []));
  }, [world, wishes]);

  if (!hunter) return <div className="grid gap-4"><SaveLoader loaded={false} onWishes={setLoaded} /><section className="panel p-2"><h2 className="bar-title mb-2">{texts.yourWishlist}</h2><HuntPlanner /></section></div>;
  if (wardrobe.failed || guild.failed) return <div className="panel"><Failed again={() => { wardrobe.again(); guild.again(); }} /></div>;
  const tabs: Tab[] = [{ id: "wishes", label: texts.wishlist, content: <HuntPlanner /> }];
  if (world) {
    const ready = craftable(hunter, world);
    tabs.push(
      { id: "smith", label: fillIn(texts.theSmithCanMakeN, { n: ready.length }), content: <Ready ready={ready} money={hunter.money} /> },
      { id: "quests", label: texts.quests, content: <Progress hunter={hunter} quests={world.quests} /> },
      { id: "items", label: texts.items, content: <Box hunter={hunter} items={world.items} /> },
      { id: "gear", label: texts.gear, content: <Gear hunter={hunter} world={world} /> },
    );
  }
  return (
    <div className="grid gap-3 lg:h-[calc(100dvh-8rem)] lg:min-h-[34rem] lg:grid-cols-[21rem_1fr] lg:grid-rows-[minmax(0,1fr)]">
      <div className="flex flex-col gap-2 max-lg:contents lg:overflow-y-auto">
        {world ? <Card hunter={hunter} world={world} /> : <div className="panel min-h-96 flex-1"><ListShimmer picture /></div>}
        <div className="max-lg:order-last"><SaveLoader loaded onWishes={setLoaded} /></div>
      </div>
      <Tabs label={texts.aboutYourHunter} tabs={tabs} className="panel min-w-0 lg:overflow-y-auto lg:overscroll-contain" />
    </div>
  );
}

const named = (needs: [number, number][], items: Items): Need[] => needs.map(([id, count]) => [id, count, items.get(id)!.name]);

/** A wish of the mod as something to hunt for: one step at the smith, as in the game. */
function goalOf(wish: Wish, { weaponOf, pieceOf }: World): Goal | null {
  const base = { key: `wish ${wish.kind} ${wish.id} ${wish.upgrade}`, wish: true };
  const goal = (needs: [number, number][]) => needs.map(([id, count]) => ({ id, count }));
  if (wish.kind === "weapon") {
    const weapon = weaponOf.get(wish.id);
    return weapon ? { ...base, name: weapon.name, note: wish.upgrade ? texts.upgradeFromYourGame : texts.fromYourGame, path: weaponPath(weapon), picture: weaponPicture(weapon.model), needs: goal(wish.upgrade ? weapon.upgrade : weapon.create) } : null;
  }
  const piece = pieceOf.get(wish.id);
  return piece ? { ...base, name: piece.name, note: texts.fromYourGame, path: `/armor/${piece.slug}/`, picture: lookOf(piece, "male") ?? lookOf(piece, "female"), needs: goal(piece.needs) } : null;
}

function Card({ hunter, world: { wardrobe, weaponOf, pieceOf, items } }: { hunter: Hunter; world: World }) {
  const outfit = useMemo<Outfit>(() => Object.fromEntries(hunter.armor.flatMap((id) => { const p = pieceOf.get(id); return p ? [[p.part, p]] : []; })), [hunter, pieceOf]);
  const leather = useMemo<Outfit>(() => Object.fromEntries((wardrobe.sets.find((s) => s.slug.startsWith("leather"))?.pieces ?? []).flatMap((id) => { const p = pieceOf.get(id); return p ? [[p.part, p]] : []; })), [wardrobe, pieceOf]);
  const totals = addUp(outfit, wardrobe.trees);
  const weapon = hunter.weapon !== null ? weaponOf.get(hunter.weapon) : undefined;
  const [from, to] = hunter.bar;
  const wear = hunter.armor.join("-");
  return (
    <section className="panel flex flex-1 flex-col" aria-label={hunter.name}>
      <div className="px-2 pt-1">
        <p className="flex items-baseline justify-between gap-3"><strong className="carved text-2xl font-normal">{hunter.name}</strong><span className="text-lg">{richText(texts.hunterRankRank, { strong: (inner) => <strong className="numbers text-2xl text-note">{inner}</strong>, rank: hunter.rank })}</span></p>
        <span className="chance block text-jade" role="img" aria-label={fillIn(texts.pointsPointsTheNextStep, { points: hunter.points, to })}><span style={{ width: `${Math.min(100, (100 * (hunter.points - from)) / Math.max(1, to - from))}%` }} /></span>
        <p className="numbers mt-1 flex flex-wrap justify-between gap-x-3 text-base text-dust"><span>{fillIn(texts.pointsPoints, { points: number(hunter.points) })}</span><span>{money(hunter.money)}</span><span>{fillIn(texts.hoursPlayed, { hours: countOf(texts.nHours, Math.floor(hunter.seconds / 3600)) })}</span></p>
      </div>
      <HunterView outfit={outfit} leather={leather} gender={hunter.gender} hair={HAIR} className="stage h-[38dvh] min-h-48 lg:h-auto lg:flex-1" />
      <ul className="grid grid-cols-6 gap-1 p-1.5">
        {weapon && (
          <li><Link href={weaponPath(weapon)} aria-label={weapon.name} {...hint(() => <Upgrade weapon={weapon} weaponOf={weaponOf} items={items} />)} className={`knot rarity-${weapon.rarity}`}><img src={asset(weaponPicture(weapon.model))} alt="" width={144} height={144} /></Link></li>
        )}
        {wornOf(outfit).map((piece) => (
          <li key={piece.id}><Link href={`/armor/?hunter=${hunter.gender}-${weapon && weapon.id > 1000 ? "gunner" : "blademaster"}&wear=${wear}`} aria-label={fillIn(texts.nameChangeTheArmor, { name: piece.name })} {...hint(() => <PiecesHint name={piece.name} pieces={[piece]} trees={wardrobe.trees} items={items} />)} className={`knot rarity-${piece.rarity} aspect-square place-items-center`}>
            <GearPicture src={lookOf(piece, hunter.gender)} icon={piece.part} rarity={piece.rarity} size={44} className="border-0! bg-none!" /></Link></li>
        ))}
      </ul>
      <p className="flex flex-wrap gap-x-3 px-2 pb-1 leading-tight">
        <span>{richText(texts.defenseDefense, { strong: (inner) => <strong className="numbers text-note">{inner}</strong>, defense: totals.defense })}</span>
        {totals.trees.filter((t) => t.skill).map((t) => <span key={t.tree.id} className={t.good ? "text-jade" : "text-most"}>{t.skill}</span>)}
      </p>
    </section>
  );
}

/** What the weapon in one's hands can become. */
function Upgrade({ weapon, weaponOf, items }: { weapon: Craft; weaponOf: Map<number, Craft>; items: Items }) {
  const next = [...weaponOf.values()].filter((w) => w.from.includes(weapon.id));
  return (
    <>
      <p className="px-2 pt-1 text-lg font-bold">{weapon.name}</p>
      {next.length ? next.map((w) => <div key={w.id}><p className="bar-title my-1 text-base">{fillIn(texts.toName, { name: w.name })}</p><NeedList needs={named(w.upgrade, items)} price={w.forge} /></div>) : <p className="px-2 pb-1 text-base text-dust">{texts.itCantBeUpgraded}</p>}
    </>
  );
}

interface Offer {
  key: string;
  /** A piece of armor, or a weapon. */
  part: Part | null;
  name: string;
  note: string;
  path: string;
  picture: string | null;
  rarity: number;
  price: number;
  needs: Need[];
}

/** Everything that the box has the materials for, and that isn't owned yet. */
function craftable({ items: have, weapons, pieces, gender }: Hunter, { weapons: all, wardrobe, weaponOf, items }: World): Offer[] {
  const enough = (needs: [number, number][]) => needs.length > 0 && needs.every(([item, count]) => (have[item] ?? 0) >= count);
  const [ownWeapons, ownPieces] = [new Set(weapons), new Set(pieces)];
  const offer = (w: Craft, how: string, needs: [number, number][]): Offer =>
    ({ key: `${w.id} ${how}`, part: null, name: w.name, note: how, path: weaponPath(w), picture: weaponPicture(w.model), rarity: w.rarity, price: w.forge, needs: named(needs, items) });
  return [
    ...all.filter((w) => !ownWeapons.has(w.id)).flatMap((w) => {
      const before = w.from.find((id) => ownWeapons.has(id));
      return [...(enough(w.create) ? [offer(w, term(w.class), w.create)] : []), ...(before !== undefined && enough(w.upgrade) ? [offer(w, fillIn(texts.fromYourName, { name: weaponOf.get(before)!.name }), w.upgrade)] : [])];
    }),
    ...wardrobe.pieces.filter((p) => !ownPieces.has(p.id) && p.looks[gender === "male" ? 0 : 1] !== null && enough(p.needs))
      .map((p) => ({ key: `piece ${p.id}`, part: p.part, name: p.name, note: PARTS[p.part], path: `/armor/${p.slug}/`, picture: lookOf(p, gender), rarity: p.rarity, price: p.forge, needs: named(p.needs, items) })),
  ].sort((a, b) => b.rarity - a.rarity);
}

function Ready({ ready, money: purse }: { ready: Offer[]; money: number }) {
  const [kind, setKind] = useState<"weapons" | "armor">(ready.some((offer) => !offer.part) ? "weapons" : "armor");
  const [cheap, setCheap] = useState(false);
  const payable = ready.filter((offer) => !cheap || offer.price <= purse);
  const shown = payable.filter((offer) => (kind === "armor") === Boolean(offer.part));
  if (!ready.length) return <p>{texts.yourBoxHasNotAll}</p>;
  return (
    <>
      <div className="mb-2 flex flex-wrap items-center gap-2">
        <div className="flex" role="group" aria-label={texts.whatToMake}>
          <button type="button" className="choice" aria-pressed={kind === "weapons"} onClick={() => setKind("weapons")}>{texts.weapons}</button>
          <button type="button" className="choice" aria-pressed={kind === "armor"} onClick={() => setKind("armor")}>{texts.armor}</button>
        </div>
        <button type="button" className="choice" aria-pressed={cheap} onClick={() => setCheap(!cheap)}>{texts.iCanPayForIt}</button>
        <p className="text-base text-dust" role="status">{shown.length ? fillIn(texts.nWithAllMaterialsIn, { n: shown.length }) : texts.noneOfThese}</p>
      </div>
      <ul className="grid gap-1.5 sm:grid-cols-2 xl:grid-cols-3">
        {shown.map((offer) => (
          <li key={offer.key}>
            <Link href={offer.path} prefetch={false} {...hint(() => <><p className="px-2 pt-1 text-lg font-bold">{offer.name}</p><NeedList needs={offer.needs} price={offer.price} /></>)} className={`hook rarity-${offer.rarity} flex h-full items-center gap-2 pr-2 leading-tight`}>
              <GearPicture src={offer.picture} icon={offer.part ?? "gear"} rarity={offer.rarity} size={52} className="border-0!" />
              <span className="min-w-0 flex-1"><strong className="block">{offer.name}</strong><span className="text-base text-dust">{offer.note}</span></span>
              <span className={`numbers text-base ${offer.price > purse ? "text-most" : "text-dust"}`}>{money(offer.price)}</span>
            </Link>
          </li>
        ))}
      </ul>
    </>
  );
}

function Progress({ hunter, quests }: { hunter: Hunter; quests: Guild["quests"] }) {
  const done = useMemo(() => new Set(hunter.done), [hunter]);
  const [rank, setRank] = useState<Rank>("village");
  const levels = [...Map.groupBy(quests.filter((q) => rankOf(q) === rank), (q) => q.stars)].sort(([a], [b]) => a - b);
  return (
    <>
      <div className="grid grid-cols-2 gap-1.5 sm:grid-cols-3 lg:grid-cols-6" role="group" aria-label={texts.rank}>
        {COUNTED.map((name) => {
          const list = quests.filter((q) => rankOf(q) === name);
          const count = list.filter((q) => done.has(q.id)).length;
          return (
            <button key={name} type="button" className="choice m-0! text-left leading-tight whitespace-normal!" aria-pressed={name === rank} onClick={() => setRank(name)}>
              <span className="flex justify-between gap-2"><span>{RANKS[name]}</span><strong className="numbers">{count}/{list.length}</strong></span>
              <span className="chance mt-1 block text-note" aria-hidden="true"><span style={{ width: `${(100 * count) / list.length}%` }} /></span>
            </button>
          );
        })}
      </div>
      {levels.map(([stars, list]) => {
        const left = list.filter((q) => !done.has(q.id));
        return (
          <section key={stars} className="mt-3 grid grid-cols-[4.5rem_1fr] gap-x-3 border-t border-weave-light pt-2">
            <h2 className="leading-tight font-bold text-note">{stars}★<span className="numbers block text-base font-normal text-dust">{fillIn(texts.nOfN2, { n: list.length - left.length, n2: list.length })}</span></h2>
            {left.length ? <ul className="flex flex-wrap gap-x-4">{left.map((q) => <li key={q.id}><Link href={`/quests/${q.slug}/`} prefetch={false} className="link inline-flex min-h-8 items-center">{q.name}</Link></li>)}</ul> : <p className="text-jade">{texts.allDone}</p>}
          </section>
        );
      })}
      <p className="mt-3 text-base text-dust">{texts.theseAreLeftToDo}</p>
    </>
  );
}

function Box({ hunter, items }: { hunter: Hunter; items: Items }) {
  const [text, setText] = useState("");
  const wanted = text.trim().toLowerCase();
  const list = Object.entries(hunter.items).flatMap(([id, count]) => { const item = items.get(Number(id)); return item ? [{ item, count }] : []; })
    .filter(({ item }) => item.name.toLowerCase().includes(wanted)).sort((a, b) => a.item.name.localeCompare(b.item.name));
  return (
    <>
      <div className="mb-2 flex items-center gap-3"><Find label={texts.findAnItem} value={text} onChange={setText} placeholder={texts.findAnItem} className="max-w-60" /><p className="text-base text-dust">{fillIn(texts.kindsInYourBoxAnd, { kinds: countOf(texts.nKinds, list.length) })}</p></div>
      <ul className="gap-6 sm:columns-2 xl:columns-3">
        {list.map(({ item, count }) => <li key={item.id} className="flex min-h-11 break-inside-avoid items-center justify-between gap-3 border-b border-weave-light leading-tight"><span className="flex items-center gap-2.5"><ItemIcon item={item} /><ItemLink item={item} className="hover:text-note hover:underline" /></span><strong className="numbers">{count}</strong></li>)}
      </ul>
    </>
  );
}

function Gear({ hunter, world: { weaponOf, pieceOf, wardrobe, items } }: { hunter: Hunter; world: World }) {
  const weapons = [...new Set(hunter.weapons)].flatMap((id) => weaponOf.get(id) ?? []);
  const pieces = [...new Set(hunter.pieces)].flatMap((id) => pieceOf.get(id) ?? []);
  return (
    <>
      <h2 className="mb-1 font-bold text-note">{countOf(texts.nWeapons, weapons.length)}</h2>
      <ul className="flex flex-wrap gap-1.5">
        {weapons.map((w) => <li key={w.id}><Link href={weaponPath(w)} prefetch={false} aria-label={w.name} {...hint(() => <Upgrade weapon={w} weaponOf={weaponOf} items={items} />)} className={`knot rarity-${w.rarity}`}><GearPicture src={weaponPicture(w.model)} rarity={w.rarity} size={56} className="border-0! bg-none!" /></Link></li>)}
      </ul>
      <h2 className="mt-4 mb-1 font-bold text-note">{fillIn(texts.piecesOfArmor, { pieces: countOf(texts.nPieces, pieces.length) })}</h2>
      <ul className="flex flex-wrap gap-1.5">
        {pieces.map((p) => <li key={p.id}><Link href={`/armor/${p.slug}/`} prefetch={false} aria-label={p.name} {...hint(() => <PiecesHint name={p.name} pieces={[p]} trees={wardrobe.trees} items={items} />)} className={`knot rarity-${p.rarity}`}><GearPicture src={lookOf(p, hunter.gender)} icon={p.part} rarity={p.rarity} size={56} className="border-0! bg-none!" /></Link></li>)}
      </ul>
    </>
  );
}
