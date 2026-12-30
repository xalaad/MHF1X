import Link from "next/link";
import { money, plural } from "@/lib/labels";
import type { ItemDetails, Source } from "@/lib/types";
import { Chance } from "./drop-list";
import { GearPicture } from "./picture";
import { RankMark } from "./rank-mark";

const FEW = 6;
const KINDS: [string, Source["kind"][]][] = [
  ["Carve", ["carve"]], ["Quest rewards", ["gift", "reward"]], ["Gather", ["spot"]], ["Other ways", ["mix", "supply"]],
];

/** All about an item: where it comes from, the best chance first, and what it makes. */
export function ItemView({ item, short = false }: { item: ItemDetails; short?: boolean }) {
  const facts = [`Rarity ${item.rarity}`, `carry ${item.carry}`, item.buy ? `costs ${money(item.buy)}` : null, item.sell ? `sells for ${money(item.sell)}` : null];
  const Heading = short ? "h3" : "h2";
  return (
    <div className="p-3">
      <p>{item.text}</p>
      <p className="text-dust">{facts.filter(Boolean).join(", ")}</p>
      <Heading className="bar-title mt-4">Where to get it</Heading>
      {!item.sources.length && <p className="p-3">{item.buy ? "Only from the shop." : "No quest, monster or place in the game gives it."}</p>}
      <div className={short ? "" : "grid gap-x-8 md:grid-cols-2"}>
        {KINDS.map(([title, kinds]) => {
          const sources = item.sources.filter((source) => kinds.includes(source.kind));
          if (!sources.length) return null;
          return (
            <section key={title} className="mt-3">
              <p className="px-3 font-bold text-note">{title}</p>
              <SourceList sources={sources.slice(0, FEW)} />
              {sources.length > FEW && (
                <details>
                  <summary className="min-h-11 px-3 py-2 text-dust">{plural(sources.length - FEW, "more place")}</summary>
                  <SourceList sources={sources.slice(FEW)} />
                </details>
              )}
            </section>
          );
        })}
      </div>
      {item.uses.length > 0 && (
        <>
          <Heading className="bar-title mt-5">What it makes</Heading>
          <ul className={short ? "" : "grid gap-x-8 sm:grid-cols-2 lg:grid-cols-3"}>
            {item.uses.map((use) => (
              <li key={use.path + use.upgrade} className="border-b border-weave-light">
                <Link href={use.path} prefetch={false} className="row min-h-14">
                  <GearPicture src={use.picture} size={44} />
                  <span className="min-w-0">
                    <span className="block truncate">{use.name}</span>
                    <span className="block text-base text-dust">{use.kind}{use.upgrade ? ", upgrade" : ""}</span>
                  </span>
                  <span className="numbers ml-auto font-bold">×{use.count}</span>
                </Link>
              </li>
            ))}
          </ul>
        </>
      )}
    </div>
  );
}

function SourceList({ sources }: { sources: Source[] }) {
  return (
    <ul>
      {sources.map((source, i) => {
        const line = (
          <>
            <span className="min-w-0 flex-1">
              <span className="block leading-tight">{source.title}{source.count > 1 && <strong className="numbers"> ×{source.count}</strong>}</span>
              <span className="block text-base leading-tight text-dust">{source.ranks.map((rank) => <RankMark key={rank} rank={rank} className="mr-1" />)}{source.note}</span>
            </span>
            {source.chance !== null && <Chance percent={source.chance} />}
          </>
        );
        return (
          <li key={i} className="border-b border-weave-light">
            {source.path ? <Link href={source.path} prefetch={false} className="row min-h-14">{line}</Link> : <span className="row min-h-14 hover:bg-transparent">{line}</span>}
          </li>
        );
      })}
    </ul>
  );
}
