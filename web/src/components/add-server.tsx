"use client";

import { type FormEvent, useEffect, useRef, useState } from "react";
import { plural } from "@/lib/labels";
import { askOwn, keepServer } from "@/lib/own-servers";
import { hunters, type OwnServerNow } from "@/lib/servers";
import { Icon } from "./icons";

const STEPS = ["Which server?", "Does it answer?", "What do you call it?"];

/** What the look at a server found, in a sentence. */
function found(now: OwnServerNow) {
  if (!now.answers) return "It does not answer now. You can add it anyway, and it shows up once it does.";
  const inFreedom = `${plural(hunters(now), "hunter")} in Monster Hunter Freedom now`;
  return now.report ? `It answers, and its live data was found: ${inFreedom}, ${plural(now.players ?? 0, "player")} in all games.` : `It answers: ${inFreedom}. It publishes no live data, so its halls are asked directly.`;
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
        <h2 id="add-server" className="carved text-2xl">Add a server</h2>
        <button type="button" className="shut" onClick={() => dialog.current?.close()}>Close<Icon name="close" className="size-4" /></button>
      </div>
      <form onSubmit={next} className="p-4" noValidate>
        <ol aria-label="Steps" className="mb-5 flex gap-1.5">{STEPS.map((title, n) => <li key={title} aria-current={n === step ? "step" : undefined} className={`h-1.5 flex-1 ${n <= step ? "bg-jade" : "bg-weave-light"}`}><span className="sr-only">{title}</span></li>)}</ol>
        <h3 className="text-xl font-bold">{step + 1}. {STEPS[step]}</h3>
        {step === 0 && (
          <label className="mt-2 block">The address of the ad hoc server, as you would enter it in PPSSPP
            <input className={`${field} mt-2`} value={host} onChange={(e) => setHost(e.target.value)} placeholder="play.example.com" autoCapitalize="none" autoComplete="off" spellCheck={false} inputMode="url" maxLength={300} />
          </label>
        )}
        {step === 1 && now && (
          <>
            <p className="mt-2 font-bold break-words">{now.host}</p>
            <p className={now.answers ? "text-note" : "text-most"}>{found(now)}</p>
            <label className="mt-4 block text-dust">Live data (data.json or status.xml), if it is somewhere else
              <input className={`${field} mt-2`} value={report} onChange={(e) => setReport(e.target.value)} placeholder="https://" autoCapitalize="none" autoComplete="off" spellCheck={false} inputMode="url" maxLength={300} />
            </label>
          </>
        )}
        {step === 2 && (
          <label className="mt-2 block">A name for your list. It stays on this device
            <input className={`${field} mt-2`} value={name} onChange={(e) => setName(e.target.value)} placeholder={now?.host} maxLength={40} autoComplete="off" />
          </label>
        )}
        <p role="status" className="mt-3 min-h-7 text-most">{busy ? <span className="text-dust">Asking the server…</span> : problem}</p>
        <div className="mt-2 flex justify-between gap-3">
          {step > 0 ? <button type="button" className="button quiet" disabled={busy} onClick={() => { setStep(step - 1); setProblem(""); }}>Back</button> : <span />}
          <button type="submit" className="button" disabled={busy}>{step === 2 ? "Add it" : step === 1 && report.trim() !== now?.report ? "Look there" : "Next"}</button>
        </div>
        <p className="mt-6 text-base text-dust">A server in your own Wi-Fi cannot be seen from a website. MHX on your phone or PC finds those by itself.</p>
      </form>
    </dialog>
  );
}
