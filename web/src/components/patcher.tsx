"use client";

import { type DragEvent, useEffect, useRef, useState } from "react";
import { identify, PatchError } from "@/lib/patcher";
import type { PatchJob, PatchNews } from "@/lib/patcher.worker";
import { asset, PATCH_SIZE, VERSION } from "@/lib/site";
import { Icon } from "./icons";

const RESULT = `MHF1X_v${VERSION}.iso`;
const STEPS = ["Choose your ISO", "Patch it", "Play"];

type State =
  | { step: "ready" }
  | { step: "checked"; iso: File }
  | { step: "working"; share: number }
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
  const input = useRef<HTMLInputElement>(null);
  const worker = useRef<Worker>(null);
  const url = state.step === "done" ? state.url : null;
  const at = { ready: 0, failed: 0, checked: 1, working: 1, done: 2 }[state.step];

  useEffect(() => () => { if (url) URL.revokeObjectURL(url); }, [url]);
  useEffect(() => () => worker.current?.terminate(), []);

  async function choose(iso?: File) {
    if (!iso || state.step === "working") return;
    try {
      await identify(iso);
      if (typeof window.showSaveFilePicker === "function") setState({ step: "checked", iso });
      else patch(iso);
    } catch (error) {
      setState({ step: "failed", reason: error instanceof PatchError ? error.message : "The browser could not read the file. Close other programs that use it and try again." });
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
      setState({ step: "failed", reason: "That is your original ISO. Keep it, and save the patched game under another name." });
      return;
    }
    patch(iso, target);
  }

  function patch(iso: File, target?: FileSystemFileHandle) {
    setState({ step: "working", share: 0 });
    worker.current?.terminate();
    const made = new Worker(new URL("../lib/patcher.worker.ts", import.meta.url), { type: "module" });
    worker.current = made;
    made.onmessage = ({ data }: MessageEvent<PatchNews>) => {
      if (data.step === "progress") setState({ step: "working", share: data.share });
      else if (data.step === "failed") setState(data);
      else setState({ step: "done", url: data.result && URL.createObjectURL(data.result) });
    };
    made.onerror = () => setState({ step: "failed", reason: "The patcher could not start. Reload the page and try again." });
    made.postMessage({ iso, target, patch: new URL(asset("/patch/mhf1x.xdelta"), location.href).href, size: PATCH_SIZE } satisfies PatchJob);
  }

  function drop(event: DragEvent) {
    event.preventDefault();
    setOver(false);
    choose(event.dataTransfer.files[0]);
  }

  return (
    <div className={`panel ${over ? "brightness-150" : ""}`} onDrop={drop} onDragOver={(e) => { e.preventDefault(); setOver(true); }} onDragLeave={() => setOver(false)}>
      <ol className="grid grid-cols-3 border-b border-slate text-center">
        {STEPS.map((name, i) => (
          <li key={name} aria-current={i === at ? "step" : undefined} className={`flex min-h-11 items-center justify-center gap-1 px-1 leading-tight ${i === at ? "lit font-bold" : i < at ? "text-jade" : "text-dust"}`}>
            {i < at && <Icon name="check" className="size-4 shrink-0" />}{name}
          </li>
        ))}
      </ol>
      <div className="p-4 sm:p-6">
        <div className="min-h-20" aria-live="polite">
          {state.step === "ready" && <p>Your own ISO of Monster Hunter Freedom, the USA version ULUS-10084. Drop it here, or choose it.</p>}
          {state.step === "checked" && <p><strong className="text-jade">This is the right game.</strong> Now choose where the patched copy goes. Your original stays as it is.</p>}
          {state.step === "working" && (
            <>
              <p className="numbers flex justify-between"><span>Building and checking your game</span><strong>{Math.floor(state.share * 100)}%</strong></p>
              <progress className="mt-2 h-4 w-full accent-jade" value={state.share} aria-label="Patching" />
            </>
          )}
          {state.step === "failed" && <p role="alert" className="border-l-4 border-most pl-3">{state.reason}</p>}
          {state.step === "done" && (
            <p><strong className="text-jade">{url ? "Your game is ready." : "Your game is saved."}</strong> It has passed every check. {url && "Save it, then open"}{!url && "Open"} it in PPSSPP and load your save in the game.</p>
          )}
        </div>
        <div className="mt-4 flex flex-wrap gap-3">
          {state.step === "checked" && <button type="button" className="button w-full sm:w-auto" onClick={() => save(state.iso)}>Patch and save</button>}
          {url && <a className="button w-full sm:w-auto" href={url} download={RESULT}>Save {RESULT}</a>}
          <button type="button" className={`button w-full sm:w-auto ${at ? "quiet" : ""}`} disabled={state.step === "working"} onClick={() => input.current?.click()}>
            {state.step === "ready" ? "Choose your ISO" : "Choose another ISO"}
          </button>
        </div>
        <p className="mt-4 text-base text-dust">Nothing is uploaded or downloaded: your browser reads the ISO from your disk and writes the patched one back. Only the patch, {Math.ceil(PATCH_SIZE / 1024)} KB, comes from here.</p>
        <input ref={input} type="file" accept=".iso" className="sr-only" tabIndex={-1} aria-label="Your ISO" onChange={(event) => { choose(event.target.files?.[0]); event.target.value = ""; }} />
      </div>
    </div>
  );
}
