"use client";

import Link from "next/link";
import { dropsLike, rankOf } from "@/lib/labels";
import type { HuntPlan } from "@/lib/types";
import type { Answer } from "@/lib/use-answer";
import { RankMark } from "./rank-mark";
import { Failed, ListShimmer } from "./states";
import words from "#locale/quests.json" with { type: "json" };

const texts = words.bestQuests;

export const planPath = (needs: { id: number; count: number }[]) =>
  needs.length ? `/api/plan/?items=${needs.map((n) => `${n.id}x${n.count}`).join()}` : null;

/** The fewest quests that give the most of what is needed, as cards of the quest counter. */
export function BestQuests({ answer: { data, failed, slow, again } }: { answer: Answer<HuntPlan> }) {
  if (failed) return <Failed again={again} />;
  if (!data) return slow ? <ListShimmer lines={3} /> : <div className="min-h-40" />;
  if (!data.quests.length) return <p className="p-3">{texts.noQuestGivesTheseLook}</p>;
  return (
    <ol className="grid gap-2 sm:grid-cols-[repeat(auto-fill,minmax(16rem,1fr))]">
      {data.quests.map((quest) => (
        <li key={quest.slug} className="quest-card">
          <Link href={`/quests/${quest.slug}/`} className="block h-full px-3.5 py-2.5 leading-tight hover:brightness-125">
            <span className="text-base text-ember"><RankMark rank={rankOf(quest)} stars={quest.stars} />{dropsLike(quest) && `, ${dropsLike(quest)}`}</span>
            <strong className="block text-lg leading-tight">{quest.name}</strong>
            {quest.monsters.length > 0 && <span className="block leading-tight text-dust">{quest.monsters.join(", ")}</span>}
            <span className="mt-1.5 block border-t border-ember/40 pt-1">
              {quest.gives.map((give) => (
                <span key={give.item} className="numbers flex justify-between gap-3 leading-snug">
                  <span>{give.item} <span className="text-base text-dust">{give.how}</span></span>
                  <strong className="text-note">{give.chance}%</strong>
                </span>
              ))}
            </span>
          </Link>
        </li>
      ))}
    </ol>
  );
}
