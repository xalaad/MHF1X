import Link from "next/link";
import { EFFECTS } from "@/data/effects";
import { chanceText, term } from "@/lib/labels";
import type { ItemDetails, Source, Use } from "@/lib/types";
import { Chance } from "./drop-list";
import { ItemIcon } from "./item-icon";
import { GearPicture } from "./picture";
import { RankMark } from "./rank-mark";
import { Tabs } from "./tabs";
import words from "#locale/items.json" with { type: "json" };
import { countOf, fillIn } from "@/lib/text";

const texts = words.itemView;

const FEW = 5;
/** So the game marks what stays in the quest. */
const SUPPLY = "(Supply Item)";
const KINDS: [string, Source["kind"][]][] = [
  [texts.huntAndCarve, ["carve"]], [texts.questRewards, ["gift", "reward"]], [texts.gather, ["spot"]], [texts.otherWays, ["shop", "mix", "supply"]],
];

/** All about an item: what it does, where it comes from with the best chance first, and what it makes. */
export function ItemView({ item, short = false }: { item: ItemDetails; short?: boolean }) {
  const Heading = short ? "h3" : "h2";
  const effects = EFFECTS[item.id];
  const facts = [[texts.rarity, String(item.rarity)], [texts.carry, String(item.carry)], [texts.buy, item.buy ? `${item.buy}z` : "–"], [texts.sell, item.sell ? `${item.sell}z` : "–"]];
  const from = <Sources item={item} wide={!short} />;
  const makes = <Uses uses={item.uses} wide={!short} />;
  return (
    <div className="p-3">
      <div className="flex items-center gap-3">
        <ItemIcon item={item} size={48} />
        <p className="min-w-0 leading-snug">{item.text.replace(SUPPLY, "")}</p>
      </div>
      {item.text.includes(SUPPLY) && <p className="rank rank-event mt-3 px-3! py-1.5! whitespace-normal!">{texts.supplyItemOnlyForThe}</p>}
      <dl className="mt-3 grid grid-cols-4 gap-1 text-center leading-tight">
        {facts.map(([name, value]) => (
          <div key={name} className={`tally rarity-${item.rarity}`}><dt className="text-base text-dust">{name}</dt><dd className={`numbers text-lg font-bold ${name === "Rarity" ? "text-(--rarity)" : ""}`}>{value}</dd></div>
        ))}
      </dl>
      {effects && (
        <section className="mt-3">
          <Heading className="bar-title">{texts.whatItDoes}</Heading>
          <dl>
            {effects.map(({ name, value, note }) => (
              <div key={name} className="flex min-h-10 items-center justify-between gap-3 border-b border-weave-light px-2 py-1 leading-tight">
                <dt>{name}{note && <span className="block text-base text-dust">{note}</span>}</dt><dd className="numbers text-lg font-bold text-note">{value}</dd>
              </div>
            ))}
          </dl>
        </section>
      )}
      {short && item.uses.length
        ? <Tabs key={item.id} label={texts.aboutThisItem} className="mt-4" tabs={[{ id: "from", label: texts.whereToGetIt, content: from }, { id: "makes", label: fillIn(texts.usedForN, { n: item.uses.length }), content: makes }]} />
        : <section className="mt-4"><Heading className="bar-title">{texts.whereToGetIt}</Heading><div className="pt-2">{from}</div></section>}
      {!short && item.uses.length > 0 && <section className="mt-4"><Heading className="bar-title">{texts.usedFor}</Heading>{makes}</section>}
    </div>
  );
}

interface Place extends Omit<Source, "note" | "chance"> {
  /** The ways to get it there, the best first. */
  ways: { note: string; chance: number | null }[];
}

/** One line for each monster, quest or place, however many ways there are to get it there. */
function placesOf(sources: Source[]): Place[] {
  const same = Map.groupBy(sources, (s) => `${s.kind} ${s.path ?? s.title} ${s.ranks.join()} ${s.stars} ${s.count}`);
  return [...same.values()].map((list) => ({ ...list[0], ways: list.map(({ note, chance }) => ({ note, chance })) }));
}

function Sources({ item, wide }: { item: ItemDetails; wide: boolean }) {
  if (!item.sources.length) return <p className="p-2">{texts.noQuestMonsterPlaceOr}</p>;
  return (
    <div className={wide ? "grid gap-x-8 gap-y-4 md:grid-cols-2" : "grid gap-4"}>
      {KINDS.map(([title, kinds]) => {
        const places = placesOf(item.sources.filter((source) => kinds.includes(source.kind)));
        if (!places.length) return null;
        return (
          <section key={title}>
            <p className="font-bold text-ember">{title}</p>
            <PlaceList places={places.slice(0, FEW)} />
            {places.length > FEW && (
              <details>
                <summary className="min-h-11 py-2 text-dust">{countOf(texts.nMorePlaces, places.length - FEW)}</summary>
                <PlaceList places={places.slice(FEW)} />
              </details>
            )}
          </section>
        );
      })}
    </div>
  );
}

const PlaceList = ({ places }: { places: Place[] }) => (
  <ul>
    {places.map(({ title, count, path, ranks, stars, ways }, i) => {
      const line = (
        <>
          <span className="min-w-0 flex-1 leading-tight">
            <span className="flex flex-wrap items-center gap-x-2 gap-y-1"><strong>{title}{count > 1 && ` ×${count}`}</strong>{ranks.map((rank) => <RankMark key={rank} rank={rank} stars={stars} />)}</span>
            <span className="mt-0.5 block text-base text-dust">{ways.map(({ note, chance }) => (ways.length > 1 && chance ? `${note} ${chanceText(chance)}` : note)).join(", ")}</span>
          </span>
          {ways[0].chance !== null && <Chance percent={ways[0].chance} />}
        </>
      );
      return (
        <li key={i} className="border-b border-weave-light">
          {path ? <Link href={path} prefetch={false} className="row min-h-14 px-2 py-1.5">{line}</Link> : <span className="row min-h-14 px-2 py-1.5 hover:bg-transparent">{line}</span>}
        </li>
      );
    })}
  </ul>
);

const Uses = ({ uses, wide }: { uses: Use[]; wide: boolean }) => (
  <ul className={wide ? "grid gap-x-8 sm:grid-cols-2 lg:grid-cols-3" : ""}>
    {uses.map((use) => (
      <li key={use.path + use.upgrade} className="border-b border-weave-light">
        <Link href={use.path} prefetch={false} className="row min-h-14 px-2">
          {use.item ? <ItemIcon item={use.item} /> : <GearPicture src={use.picture} size={44} />}
          <span className="min-w-0 leading-tight">
            <strong className="block truncate">{use.name}</strong>
            <span className="block text-base text-dust">{term(use.kind)}{use.upgrade ? texts.upgrade : ""}</span>
          </span>
          <span className="numbers ml-auto font-bold">×{use.count}</span>
        </Link>
      </li>
    ))}
  </ul>
);
