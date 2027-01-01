"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import { day } from "@/data/changelog";
import { COUNT, GROUPS, PLAN, type Stage, type Status, type Test, type TestGroup, UPDATED } from "@/data/testing";
import { kept } from "@/lib/kept";
import { NAME, SOURCE } from "@/lib/site";
import { fillIn } from "@/lib/text";
import { GitHub, Icon } from "./icons";
import words from "#locale/testing.json" with { type: "json" };

const texts = words.page;
const { read, write, use } = kept<{ done: string[] }>("tests", { done: [] });

const WHERE = [["all", texts.all], ["offline", texts.offline], ["online", texts.online]] as const;
const COLOURS: Record<Status | Stage, string> = { passed: "text-jade", done: "text-jade", open: "text-dust", planned: "text-dust", testing: "text-note", next: "text-note", failed: "text-ember" };
const passed = (tests: Test[]) => tests.filter(({ status }) => status === "passed").length;
const share = (part: number, all: number) => `${Math.round((part / all) * 100)}%`;

const problem = (test: Test) => `${SOURCE}/issues/new?${new URLSearchParams({ title: fillIn(texts.issueTitle, { id: test.id }), body: fillIn(texts.issueBody, { do: test.do, expect: test.expect }) })}`;

/** The checklist of the whole mod, and the plan beside it. What passed is checked; a tick for the rest stays on this device. */
export function TestList() {
  const { done } = use();
  const mine = GROUPS.flatMap(({ tests }) => tests).filter(({ id, status }) => status !== "passed" && done.includes(id)).map(({ id }) => id);
  const [where, setWhere] = useState<(typeof WHERE)[number][0]>("all");
  const [still, setStill] = useState(false);
  const [open, setOpen] = useState(() => new Set<string>());
  const [copied, setCopied] = useState(false);

  // An address with a group in it opens that group
  useEffect(() => {
    const go = () => {
      const id = location.hash.slice(1);
      if (!GROUPS.some((group) => group.id === id)) return;
      setWhere("all");
      setStill(false);
      setOpen((before) => new Set(before).add(id));
      requestAnimationFrame(() => document.getElementById(id)?.scrollIntoView());
    };
    go();
    addEventListener("hashchange", go);
    return () => removeEventListener("hashchange", go);
  }, []);

  const tick = (id: string) => { const { done } = read(); write({ done: done.includes(id) ? done.filter((one) => one !== id) : [...done, id] }); };
  const shown = GROUPS.filter((group) => where === "all" || group.where === where)
    .map((group) => ({ group, tests: still ? group.tests.filter(({ status }) => status !== "passed") : group.tests })).filter(({ tests }) => tests.length);
  const copy = async () => {
    const lines = GROUPS.flatMap(({ name, tests }) => [`**${name}**`, ...tests.map((test) => `- [${test.status === "passed" || mine.includes(test.id) ? "x" : " "}] ${test.do}`), ""]);
    await navigator.clipboard.writeText([fillIn(texts.results, { name: NAME, date: day(new Date().toISOString().slice(0, 10)) }), "", ...lines].join("\n"));
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  };

  return (
    <div className="grid items-start gap-5 lg:grid-cols-[1fr_21rem]">
      <div className="min-w-0">
        <section className="panel p-3" aria-label={texts.tests}>
          <div className="flex flex-wrap items-baseline justify-between gap-x-4">
            <p className="carved numbers text-2xl">{fillIn(texts.passedOf, { ...COUNT })}</p>
            <p className="numbers text-base text-dust">{mine.length > 0 && <span className="mr-3 text-note">{fillIn(texts.mine, { mine: mine.length })}</span>}{fillIn(texts.updated, { date: day(UPDATED) })}</p>
          </div>
          <div className="trial-bar mt-2" aria-hidden="true">{GROUPS.map(({ id, tests }) => <span key={id} style={{ flexGrow: tests.length }}><i style={{ width: share(passed(tests), tests.length) }} /></span>)}</div>
          <div className="mt-3 flex flex-wrap gap-2">
            <div role="group" aria-label={texts.where} className="flex gap-1">
              {WHERE.map(([id, name]) => <button key={id} type="button" className="choice" aria-pressed={where === id} onClick={() => setWhere(id)}>{name}</button>)}
            </div>
            <button type="button" className="choice" aria-pressed={still} onClick={() => setStill(!still)}>{texts.still} <span className="numbers text-base">{COUNT.all - COUNT.passed}</span></button>
          </div>
        </section>
        <div className="mt-3 grid gap-2">
          {shown.map(({ group, tests }) => (
            <Trial key={group.id} group={group} tests={tests} mine={mine} tick={tick} open={still || open.has(group.id)} turn={() => { setStill(false); setOpen((before) => { const next = new Set(still ? [] : before); if (!next.delete(group.id) && !still) next.add(group.id); return next; }); }} />
          ))}
        </div>
      </div>
      <aside className="grid gap-3 lg:sticky lg:top-20">
        <section className="panel p-3">
          <h2 className="carved text-xl">{texts.plan}</h2>
          <p className="text-base leading-snug text-dust">{texts.planAbout}</p>
          <ol className="mt-3 border-l-2 border-slate">
            {PLAN.map(({ id, name, about, status, version, date }) => (
              <li key={id} className="relative pb-3 pl-4 last:pb-0">
                <span className={`absolute top-1.5 -left-[7px] size-3 rotate-45 ${status === "testing" ? "bg-note" : status === "done" ? "bg-jade" : "bg-dust"}`} aria-hidden="true" />
                <h3 className="leading-tight font-bold">{name}</h3>
                <p className="text-base leading-snug text-dust">{about}</p>
                <p className={`numbers text-base ${COLOURS[status]}`}>{words.status[status]}{version && ` ${version}`} <time dateTime={date} className="text-dust">{day(date)}</time></p>
              </li>
            ))}
          </ol>
          <Link href="/changelog/" className="link mt-2 inline-flex min-h-11 items-center">{texts.releasedVersions}</Link>
        </section>
        <div className="grid gap-2 sm:max-lg:grid-cols-2">
          <button type="button" className="button" onClick={copy}><Icon name={copied ? "check" : "plan"} className="size-5" />{copied ? texts.copied : texts.copy}</button>
          <a href={`${SOURCE}/blob/main/docs/TESTING.md`} className="button quiet"><GitHub className="size-5" />{texts.file}</a>
          {mine.length > 0 && <button type="button" className="link min-h-11 text-dust" onClick={() => write(null)}>{texts.forget}</button>}
        </div>
      </aside>
    </div>
  );
}

/** One group, closed until somebody wants it. */
function Trial({ group, tests, mine, tick, open, turn }: { group: TestGroup; tests: Test[]; mine: string[]; tick: (id: string) => void; open: boolean; turn: () => void }) {
  const done = passed(group.tests);
  return (
    <details id={group.id} open={open} className="trial scroll-mt-20">
      <summary onClick={(event) => { event.preventDefault(); turn(); }}>
        <h2 className="min-w-0 flex-1 text-xl leading-tight font-bold">{group.name}</h2>
        <span className="text-base text-dust max-sm:hidden">{texts[group.where]}</span>
        <span className={`numbers w-16 text-end ${done === group.tests.length ? "text-jade" : "text-note"}`} aria-label={fillIn(texts.passedOf, { passed: done, all: group.tests.length })}>{done}/{group.tests.length}</span>
      </summary>
      {group.needs && <p className="px-3 pb-2 text-base text-dust">{group.needs}</p>}
      <ol>
        {tests.map((test) => {
          const sure = test.status === "passed", ticked = sure || mine.includes(test.id);
          return (
            <li key={test.id} className="trial-test">
              <button type="button" role="checkbox" aria-checked={ticked} aria-label={fillIn(sure ? texts.done : texts.tick, { what: test.do })} disabled={sure} className="trial-tick" onClick={() => tick(test.id)}><span>{ticked && <Icon name="check" className="size-5" />}</span></button>
              <div className="grid min-w-0 gap-x-4 sm:grid-cols-[1fr_auto]">
                <div className="self-center">
                  <p className="leading-snug font-bold">{test.do}</p>
                  <p className="leading-snug text-dust">{test.expect}</p>
                </div>
                <p className="numbers flex flex-wrap content-center items-center gap-x-2 text-base sm:w-44 sm:justify-end">
                  <span className={`font-bold ${COLOURS[test.status]}`}>{words.status[test.status]}</span>
                  {test.version && <span className="text-dust">{test.version}</span>}
                  {test.on && <span className="text-dust">{words.on[test.on]}</span>}
                  {test.date && test.status !== "open" && <time dateTime={test.date} className="text-dust">{day(test.date)}</time>}
                  <a href={problem(test)} aria-label={`${texts.report}: ${test.do}`} className="link inline-flex min-h-8 items-center max-sm:ml-auto">{texts.report}</a>
                </p>
              </div>
            </li>
          );
        })}
      </ol>
    </details>
  );
}
