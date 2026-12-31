"use client";

import { type FormEvent, useEffect, useRef, useState } from "react";
import { askOwn, keepServer } from "@/lib/own-servers";
import { hunters, type OwnServerNow } from "@/lib/servers";
import { Icon } from "./icons";
import words from "#locale/online.json" with { type: "json" };
import { countOf, fillIn } from "@/lib/text";

const texts = words.addServer;

const STEPS = [texts.whichServer, texts.doesItAnswer, texts.whatDoYouCallIt];

/** What the look at a server found, in a sentence. */
function found(now: OwnServerNow) {
  if (!now.answers) return texts.itDoesNotAnswerNow;
  const inFreedom = fillIn(texts.huntersInMonsterHunterFreedom, { hunters: countOf(texts.nHunters, hunters(now)) });
  return now.report ? fillIn(texts.itAnswersAndItsLive, { inFreedom, players: countOf(texts.nPlayers, now.players ?? 0) }) : fillIn(texts.itAnswersInfreedomItPublishes, { inFreedom });
}

/** Adds a server of one's own choice in three steps: its address, a look at it, a name. */
export function AddServer({ close, added }: { close: () => void; added: (host: string) => void }) {
  const dialog = useRef<HTMLDialogElement>(null);
  const [step, setStep] = useState(0);
  const [host, setHost] = useState("");
  const [report, setReport] = useState("");
  const [name, setName] = useState("");
  const [now, setNow] = useState<OwnServerNow | null>(null);
  const [busy, setBusy] = useState(false);
  const [problem, setProblem] = useState("");

  useEffect(() => { dialog.current?.showModal(); }, []);
  useEffect(() => { dialog.current?.querySelector("input")?.focus(); }, [step]);

  async function look(at: string) {
    setBusy(true);
    setProblem("");
    try {
      const answer = await askOwn(host.trim().toLowerCase().replace(/^https?:\/\//, "").replace(/\/.*$/, "").replace(/:27312$/, ""), at.trim());
      setNow(answer);
      setReport(answer.report || at.trim());
      setStep(1);
    } catch (e) {
      setProblem((e as Error).message);
    }
    setBusy(false);
  }

  function next(event: FormEvent) {
    event.preventDefault();
    if (busy) return;
    if (step === 0) look("");
    else if (step === 1 && report.trim() !== now!.report) look(report);
    else if (step === 1) setStep(2);
    else {
      keepServer({ host: now!.host, name: name.trim().slice(0, 40) || now!.host, report: now!.report });
      added(now!.host);
    }
  }

  const field = "min-h-11 w-full border border-slate border-b-3 border-b-jade bg-[#0a1710] px-3 text-bone";
  return (
    <dialog ref={dialog} className="sheet from-side panel" aria-labelledby="add-server" onClose={close} onClick={(event) => event.target === event.currentTarget && dialog.current?.close()}>
      <div className="flex items-center justify-between bg-weave pl-3">
        <h2 id="add-server" className="carved text-2xl">{texts.addAServer}</h2>
        <button type="button" className="shut" onClick={() => dialog.current?.close()}>{texts.close}<Icon name="close" className="size-4" /></button>
      </div>
      <form onSubmit={next} className="p-4" noValidate>
        <ol aria-label={texts.steps} className="mb-5 flex gap-1.5">{STEPS.map((title, n) => <li key={title} aria-current={n === step ? "step" : undefined} className={`h-1.5 flex-1 ${n <= step ? "bg-jade" : "bg-weave-light"}`}><span className="sr-only">{title}</span></li>)}</ol>
        <h3 className="text-xl font-bold">{step + 1}. {STEPS[step]}</h3>
        {step === 0 && (
          <label className="mt-2 block">{texts.theAddressOfTheAd}
            <input className={`${field} mt-2`} value={host} onChange={(e) => setHost(e.target.value)} placeholder="play.example.com" autoCapitalize="none" autoComplete="off" spellCheck={false} inputMode="url" maxLength={300} />
          </label>
        )}
        {step === 1 && now && (
          <>
            <p className="mt-2 font-bold break-words">{now.host}</p>
            <p className={now.answers ? "text-note" : "text-most"}>{found(now)}</p>
            <label className="mt-4 block text-dust">{texts.liveDataDataJsonOr}
              <input className={`${field} mt-2`} value={report} onChange={(e) => setReport(e.target.value)} placeholder="https://" autoCapitalize="none" autoComplete="off" spellCheck={false} inputMode="url" maxLength={300} />
            </label>
          </>
        )}
        {step === 2 && (
          <label className="mt-2 block">{texts.aNameForYourList}
            <input className={`${field} mt-2`} value={name} onChange={(e) => setName(e.target.value)} placeholder={now?.host} maxLength={40} autoComplete="off" />
          </label>
        )}
        <p role="status" className="mt-3 min-h-7 text-most">{busy ? <span className="text-dust">{texts.askingTheServer}</span> : problem}</p>
        <div className="mt-2 flex justify-between gap-3">
          {step > 0 ? <button type="button" className="button quiet" disabled={busy} onClick={() => { setStep(step - 1); setProblem(""); }}>{texts.back}</button> : <span />}
          <button type="submit" className="button" disabled={busy}>{step === 2 ? texts.addIt : step === 1 && report.trim() !== now?.report ? texts.lookThere : texts.next}</button>
        </div>
        <p className="mt-6 text-base text-dust">{texts.aServerInYourOwn}</p>
      </form>
    </dialog>
  );
}
