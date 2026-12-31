"use client";

import { type DragEvent, useEffect, useRef, useState } from "react";
import { identify, PatchError } from "@/lib/patcher";
import type { PatchJob, PatchNews } from "@/lib/patcher.worker";
import { asset, PATCH_SIZE, VERSION } from "@/lib/site";
import { Icon } from "./icons";
import { PlayGuide } from "./play-guide";
import words from "#locale/patcher.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.patcher;

const RESULT = fillIn(texts.mhf1xVVersionIso, { version: VERSION });
const STEPS = [[texts.choose, texts.yourOwnIso], [texts.patch, texts.takesSeconds], [texts.play, texts.aloneOrOnline]];
const size = (bytes: number) => `${Math.round(bytes / 2 ** 20)} MB`;

type State =
  | { step: "ready" }
  | { step: "checked"; iso: File }
  | { step: "working"; iso: File; share: number }
  | { step: "done"; url: string | null }
  | { step: "failed"; reason: string };

declare global {
  interface Window {
    showSaveFilePicker?: (options: { suggestedName: string; types: { accept: Record<string, string[]> }[] }) => Promise<FileSystemFileHandle>;
  }
}

/** Reads the visitor's ISO, and writes the patched one to their disk. Nothing is sent anywhere. */
export function Patcher() {
  const [state, setState] = useState<State>({ step: "ready" });
  const [over, setOver] = useState(false);
  const [guide, setGuide] = useState(false); // somebody who has patched before looks at the last step
  const input = useRef<HTMLInputElement>(null);
  const worker = useRef<Worker>(null);
  const url = state.step === "done" ? state.url : null;
  const now = { ready: 0, failed: 0, checked: 1, working: 1, done: 2 }[state.step];
  const at = guide ? 2 : now;

  useEffect(() => () => { if (url) URL.revokeObjectURL(url); }, [url]);
  useEffect(() => () => worker.current?.terminate(), []);

  async function choose(iso?: File) {
    if (!iso || state.step === "working") return;
    setGuide(false);
    try {
      await identify(iso);
      if (typeof window.showSaveFilePicker === "function") setState({ step: "checked", iso });
      else patch(iso);
    } catch (error) {
      setState({ step: "failed", reason: error instanceof PatchError ? error.message : texts.theBrowserCouldNotRead });
    }
  }

  async function save(iso: File) {
    let target: FileSystemFileHandle;
    try {
      target = await window.showSaveFilePicker!({ suggestedName: RESULT, types: [{ accept: { "application/octet-stream": [".iso"] } }] });
    } catch {
      return; // closed without a choice
    }
    const there = await target.getFile();
    if (there.name === iso.name && there.size === iso.size && there.lastModified === iso.lastModified) {
      setState({ step: "failed", reason: texts.thatIsYourOriginalIso });
      return;
    }
    patch(iso, target);
  }

  function patch(iso: File, target?: FileSystemFileHandle) {
    setState({ step: "working", iso, share: 0 });
    worker.current?.terminate();
    const made = new Worker(new URL("../lib/patcher.worker.ts", import.meta.url), { type: "module" });
    worker.current = made;
    made.onmessage = ({ data }: MessageEvent<PatchNews>) => {
      if (data.step === "progress") setState({ step: "working", iso, share: data.share });
      else if (data.step === "failed") setState(data);
      else setState({ step: "done", url: data.result && URL.createObjectURL(data.result) });
    };
    made.onerror = () => setState({ step: "failed", reason: texts.thePatcherCouldNotStart });
    made.postMessage({ iso, target, patch: new URL(asset("/patch/mhf1x.xdelta"), location.href).href, size: PATCH_SIZE } satisfies PatchJob);
  }

  function drop(event: DragEvent) {
    event.preventDefault();
    setOver(false);
    choose(event.dataTransfer.files[0]);
  }

  const iso = state.step === "checked" || state.step === "working" ? state.iso : null;
  const share = state.step === "working" ? state.share : 0;
  return (
    <div className="anvil" onDrop={drop} onDragOver={(e) => { e.preventDefault(); setOver(true); }} onDragLeave={() => setOver(false)}>
      <ol className="anvil-steps">
        {STEPS.map(([name, about], i) => (
          <li key={name} data-look={i === at ? "now" : i < now ? "done" : undefined}>
            <button type="button" aria-current={i === at ? "step" : undefined} disabled={i !== 2 && i !== now} onClick={() => setGuide(i === 2)}>
              <span className="anvil-mark">{i < now && i !== at ? <Icon name="check" className="size-6" /> : i + 1}</span>
              <span><strong>{name}</strong><small>{about}</small></span>
            </button>
          </li>
        ))}
      </ol>
      <div className="anvil-body" aria-live="polite">
        {at === 0 && (
          <>
            {state.step === "failed" && <p role="alert" className="mb-4 border-l-4 border-most bg-[#0008] p-3"><strong>{texts.thatDidNotWork}</strong> {state.reason}</p>}
            <button type="button" className="anvil-drop" data-over={over || undefined} onClick={() => input.current?.click()}>
              <img src={asset("/game/carving.webp")} alt="" />
              <span className="carved text-2xl">{over ? texts.letItGo : texts.chooseYourIso}</span>
              <span className="max-sm:hidden">{texts.orDropItHere}</span>
            </button>
            <ul className="anvil-needs">
              {[texts.monsterHunterFreedomUsaUlus, texts.completeAndUnmodified, texts.n750MbOfFreeSpace].map((need) => <li key={need}><Icon name="check" className="size-5 shrink-0 text-jade" />{need}</li>)}
            </ul>
          </>
        )}
        {at === 1 && iso && (
          <>
            <div className="anvil-files">
              <p><small>{texts.yourIso}</small><strong className="break-all">{iso.name}</strong><span className="text-jade">{fillIn(texts.sizeTheRightGame, { size: size(iso.size) })}</span></p>
              <Icon name="next" className="size-8 text-note" />
              <p className="new"><small>{texts.newBesideIt}</small><strong className="break-all">{RESULT}</strong><span className="text-dust">{texts.yourOriginalStaysAsIt}</span></p>
            </div>
            {state.step === "checked" ? (
              <>
                <button type="button" className="button anvil-go" onClick={() => save(iso)}>{texts.patchAndSave}</button>
                <p className="mt-2 text-center text-dust">{texts.youChooseWhereTheNew}</p>
              </>
            ) : (
              <div className="mt-5">
                <p className="numbers flex justify-between text-lg"><span>{share < 1 ? texts.forgingYourGameAndChecking : texts.lastCheck}</span><strong>{Math.floor(share * 100)}%</strong></p>
                <progress className="anvil-bar" value={share} aria-label={texts.patching} />
              </div>
            )}
          </>
        )}
        {at === 2 && (
          <>
            {state.step === "done" && (
              <div className="anvil-done">
                <Icon name="check" className="size-10 shrink-0" />
                <p className="grow"><strong className="carved block text-2xl">{url ? texts.yourGameIsReady : texts.yourGameIsSaved}</strong>{url ? texts.itPassedEveryCheckSave : texts.itPassedEveryCheckNow}</p>
                {url && <a className="button" href={url} download={RESULT}>{texts.saveTheGame}</a>}
              </div>
            )}
            <PlayGuide />
          </>
        )}
        {now > 0 && state.step !== "working" && !guide && <button type="button" className="link mt-4 min-h-11" onClick={() => input.current?.click()}>{texts.chooseAnotherIso}</button>}
      </div>
      <p className="anvil-foot">{fillIn(texts.yourGameNeverLeavesThis, { ceil: Math.ceil(PATCH_SIZE / 1024) })}</p>
      <input ref={input} type="file" accept=".iso" className="sr-only" tabIndex={-1} aria-label={texts.yourIso} onChange={(event) => { choose(event.target.files?.[0]); event.target.value = ""; }} />
    </div>
  );
}
