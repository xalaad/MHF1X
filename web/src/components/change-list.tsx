"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import { anchor, CHANGELOG, day, type Kind, KINDS } from "@/data/changelog";
import { SOURCE } from "@/lib/site";
import { Find } from "./find";
import { GitHub } from "./icons";
import words from "#locale/changelog.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.changeList;

const COLOURS: Record<Kind, string> = { new: "text-jade", better: "text-note", fixed: "text-ember" };
const total = (kind: Kind | null) => CHANGELOG.reduce((sum, { changes }) => sum + changes.filter((change) => !kind || change.kind === kind).length, 0);

/** All versions on one line down the page. A filter or a search leaves only the changes that fit, and opens them. */
export function ChangeList() {
  const [kind, setKind] = useState<Kind | null>(null);
  const [words, setWords] = useState("");
  const [open, setOpen] = useState(() => new Set(CHANGELOG.slice(0, 4).map(({ version }) => version)));

  // An address with a version in it opens that version
  useEffect(() => {
    const go = () => {
      const entry = CHANGELOG.find(({ version }) => `#${anchor(version)}` === location.hash);
      if (!entry) return;
      setKind(null);
      setWords("");
      setOpen((before) => new Set(before).add(entry.version));
      requestAnimationFrame(() => document.getElementById(anchor(entry.version))?.scrollIntoView());
    };
    go();
    addEventListener("hashchange", go);
    return () => removeEventListener("hashchange", go);
  }, []);

  const asked = words.toLowerCase().split(/\s+/).filter(Boolean);
  const narrowed = kind !== null || asked.length > 0;
  const shown = CHANGELOG.map((entry) => ({
    ...entry,
    changes: entry.changes.filter((change) => {
      const text = `${entry.version} ${entry.title} ${change.text} ${change.link?.name ?? ""}`.toLowerCase();
      return (!kind || change.kind === kind) && asked.every((word) => text.includes(word));
    }),
  })).filter(({ changes }) => changes.length);
  const found = shown.reduce((sum, { changes }) => sum + changes.length, 0);

  return (
    <div className="min-w-0">
      <div className="mb-4 grid gap-2 sm:grid-cols-[auto_1fr]">
        <div className="scroll-row" role="group" aria-label={texts.kindOfChange}>
          {[{ kind: null, name: texts.all }, ...KINDS].map((choice) => (
            <button key={choice.name} type="button" className="choice shrink-0" aria-pressed={kind === choice.kind} onClick={() => setKind(choice.kind)}>
              {choice.name} <span className="numbers text-base">{total(choice.kind)}</span>
            </button>
          ))}
        </div>
        <Find label={texts.searchTheChanges} placeholder={texts.farmSmith117} value={words} onChange={setWords} count={found} />
      </div>
      {!shown.length && <p>{texts.noChangeFitsTryAnother}</p>}
      <ol className="border-l-2 border-slate">
        {shown.map(({ version, date, title, source, changes }) => {
          const newest = version === CHANGELOG[0].version;
          return (
            <li key={version} id={anchor(version)} className="relative scroll-mt-20 pb-2 pl-4">
              <span className={`absolute top-4 -left-[7px] size-3 rotate-45 ${newest ? "bg-note" : "bg-jade"}`} aria-hidden="true" />
              <details open={narrowed || open.has(version)} className={newest ? "panel p-2" : undefined}>
                <summary className="min-h-11 flex-wrap" onClick={(event) => {
                  event.preventDefault();
                  if (narrowed) return;
                  setOpen((before) => { const next = new Set(before); if (!next.delete(version)) next.add(version); return next; });
                }}>
                  <h2 className="carved numbers text-xl">{version}</h2>
                  <span className="font-bold">{title}</span>
                  {newest && <span className="bg-pick px-1.5 text-base text-white">{texts.newest}</span>}
                </summary>
                <ul className="mt-1 grid gap-1.5">
                  {changes.map(({ kind, text, link }) => (
                    <li key={text} className="grid grid-cols-[4rem_1fr] leading-snug">
                      <span className={`text-base font-bold ${COLOURS[kind]}`}>{KINDS.find((k) => k.kind === kind)!.name}</span>
                      <span className="max-w-[70ch]">{text}{link && <> <Link href={link.href} className="link whitespace-nowrap text-jade">{link.name}</Link></>}</span>
                    </li>
                  ))}
                </ul>
                <p className="flex flex-wrap items-center gap-x-4 text-base text-dust">
                  {date && <time dateTime={date}>{day(date)}</time>}
                  <a href={`#${anchor(version)}`} className="link inline-flex min-h-11 items-center">{fillIn(texts.linkToVersion, { version })}</a>
                  {source && <a href={SOURCE + source} className="link inline-flex min-h-11 items-center gap-1.5"><GitHub className="size-4" />{texts.onGithub}</a>}
                </p>
              </details>
            </li>
          );
        })}
      </ol>
    </div>
  );
}
