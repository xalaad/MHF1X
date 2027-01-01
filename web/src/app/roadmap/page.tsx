import Link from "next/link";
import { GitHub, Icon } from "@/components/icons";
import { ItemIcon } from "@/components/item-icon";
import { PageHead } from "@/components/page-head";
import { day } from "@/data/changelog";
import { PLAN, PLANNED, type Stage, suggest, SUGGESTIONS } from "@/data/plan";
import { itemLines } from "@/lib/data/items";
import { GAME, NAME, pageMetadata, SOURCE } from "@/lib/site";
import { fillIn } from "@/lib/text";
import menu from "#locale/menu.json" with { type: "json" };
import words from "#locale/plan.json" with { type: "json" };

const texts = words.page;
const COLORS: Record<Stage, string> = { done: "text-jade", testing: "text-note", next: "text-note", planned: "text-dust" };

export const metadata = pageMetadata({ title: fillIn(texts.metaTitle, { name: NAME }), description: fillIn(texts.metaDescription, { name: NAME, game: GAME }), path: "/roadmap/" });

/** The plan down the page, and beside it where to suggest something. */
export default function RoadmapPage() {
  const items = itemLines();
  return (
    <>
      <PageHead title={texts.title} path="/roadmap/"><p>{fillIn(texts.about, { name: NAME })}</p></PageHead>
      <div className="grid items-start gap-6 lg:grid-cols-[1fr_19rem]">
        <ol className="min-w-0 border-l-2 border-slate" aria-label={texts.plan}>
          {PLAN.map((plan) => {
            const now = plan.status === "testing";
            return (
              <li key={plan.id} id={plan.id} className="relative scroll-mt-20 pb-3 pl-4 last:pb-0">
                <span className={`absolute top-5 -left-[7px] size-3 rotate-45 ${now ? "bg-note" : plan.status === "done" ? "bg-jade" : "bg-dust"}`} aria-hidden="true" />
                <section className={`grid grid-cols-[3rem_1fr] gap-x-3 p-3 ${now ? "panel" : "trial"}`}>
                  <ItemIcon item={items.find(({ slug }) => slug.replace(/-\d+$/, "") === plan.icon)!} size={40} />
                  <div className="min-w-0">
                    <div className="flex flex-wrap items-baseline gap-x-3">
                      <h2 className="min-w-0 flex-1 basis-60 text-xl leading-tight font-bold">{plan.name}</h2>
                      <p className="numbers"><strong>{plan.when}</strong> <span className={`ml-1 text-base ${COLORS[plan.status]}`}>{words.status[plan.status]}</span></p>
                    </div>
                    <p className="mt-1 max-w-[70ch] leading-snug">{plan.about}</p>
                    <div className="flex flex-wrap items-center justify-between gap-x-4 text-base text-dust">
                      <p className="leading-snug">{texts.first} {plan.first}.</p>
                      <a href={suggest(plan)} className="link inline-flex min-h-11 items-center" aria-label={fillIn(texts.sayLabel, { name: plan.name })}>{texts.say}</a>
                    </div>
                  </div>
                </section>
              </li>
            );
          })}
        </ol>
        <aside className="panel grid gap-2 p-3 lg:sticky lg:top-20">
          <p className="text-base leading-snug text-dust">{texts.suggestAbout}</p>
          <a href={suggest()} className="button"><GitHub className="size-5" />{texts.suggest}</a>
          <a href={SUGGESTIONS} className="button quiet">{texts.suggestions}</a>
          <ul>
            {([["/testing/", menu.testing.name], ["/changelog/", menu.changelog.name]] as const).map(([href, name]) => <li key={href}><Link href={href} className="row px-1!"><Icon name="next" className="size-4 text-note" />{name}</Link></li>)}
            {[[`${SOURCE}/issues`, texts.report], [`${SOURCE}/blob/main/docs/ROADMAP.md`, texts.file]].map(([href, name]) => <li key={href}><a href={href} className="row px-1!"><Icon name="next" className="size-4 text-note" />{name}</a></li>)}
          </ul>
          <p className="numbers text-base text-dust">{fillIn(texts.updated, { date: day(PLANNED) })}</p>
        </aside>
      </div>
    </>
  );
}
