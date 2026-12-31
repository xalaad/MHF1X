import type { Metadata } from "next";
import Link from "next/link";
import words from "#locale/site.json" with { type: "json" };

const texts = words.notFound;

export const metadata: Metadata = { title: texts.pageNotFound, robots: { index: false } };

export default function NotFound() {
  return (
    <section className="panel mx-auto mt-16 max-w-lg">
      <h1 className="bar-title">{texts.questFailed}</h1>
      <div className="p-5">
        <p>{texts.thereIsNoPageAt}</p>
        <Link href="/quests/" className="button mt-5">{texts.backToTheQuestBoard}</Link>
      </div>
    </section>
  );
}
