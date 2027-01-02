// Patches beside the page, so that it stays smooth. The ISO is only read here, on the visitor's own device.
import { block, PLACE } from "./options";
import { applyPatch, identify, PatchError } from "./patcher";
import words from "#locale/patcher.json" with { type: "json" };

const texts = words.patcherWorker;

export interface PatchJob {
  iso: File;
  /** The address of the patch and its size, to notice if it didn't arrive whole. */
  patch: string;
  size: number;
  /** Every setting, by its number. */
  settings: number[];
  /** Where to write the result. Without it, the result comes back for the Save button. */
  target?: FileSystemFileHandle;
}

export type PatchNews = { step: "progress"; share: number } | { step: "done"; result: Blob | null } | { step: "failed"; reason: string };

const tell = (news: PatchNews) => postMessage(news);

async function load({ patch, size }: PatchJob) {
  const response = await fetch(patch).catch(() => null);
  const data = response?.ok ? new Uint8Array(await response.arrayBuffer()) : null;
  if (data?.length !== size) throw new PatchError(texts.thePatchCouldNotBe);
  return data;
}

async function work(job: PatchJob) {
  await identify(job.iso);
  const patch = await load(job);
  const change = { at: PLACE, data: block(job.settings) };
  const progress = (share: number) => tell({ step: "progress", share });
  if (!job.target) return applyPatch(job.iso, patch, progress, undefined, change);
  // The browser keeps what is written aside until close, so a failure leaves no broken file
  const file = await job.target.createWritable();
  try {
    await applyPatch(job.iso, patch, progress, (piece) => file.write(piece), change);
    await file.close();
  } catch (error) {
    await file.abort().catch(() => {});
    throw error;
  }
  return null;
}

addEventListener("message", ({ data }: MessageEvent<PatchJob>) => {
  work(data).then((result) => tell({ step: "done", result })).catch((error) => {
    if (!(error instanceof PatchError)) console.error(error);
    const full = error instanceof DOMException && error.name === "QuotaExceededError";
    tell({ step: "failed", reason: error instanceof PatchError ? error.message : full ? texts.thereIsNotEnoughFree
      : texts.theBrowserCouldNotRead });
  });
});
