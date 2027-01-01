"use client";

import { useEffect, useRef } from "react";
import type { QuestDetails } from "@/lib/data/quests";
import type { useAnswer } from "@/lib/use-answer";
import { Icon } from "./icons";
import { QuestSide } from "./quest-view";
import { Failed, ListShimmer } from "./states";
import words from "#locale/quests.json" with { type: "json" };

const texts = words.questBoard;

/** The quest that was asked for, with all it gives. */
export function Chosen({ answer: { data, failed, slow, again }, slug, onOpen }: { answer: ReturnType<typeof useAnswer<QuestDetails>>; slug: string | null; onOpen: (slug: string) => void }) {
  if (failed) return <Failed again={again} />;
  // The last one stays until the next has come, unless that takes long
  if (data && (data.slug === slug || !slow)) return <QuestSide key={data.slug} quest={data} onOpen={onOpen} />;
  return slow ? <ListShimmer lines={9} /> : null;
}

/** On a phone it comes in from the side. */
export function Sheet({ open, label = texts.theChosenQuest, title = texts.quest, onClose, children }: { open: boolean; label?: string; title?: string; onClose: () => void; children: React.ReactNode }) {
  const dialog = useRef<HTMLDialogElement>(null);
  useEffect(() => {
    if (open && !dialog.current?.open) dialog.current?.showModal();
    if (!open) dialog.current?.close();
  }, [open]);
  return (
    <dialog ref={dialog} className="sheet from-side panel" aria-label={label} onClose={onClose} onClick={(event) => event.target === event.currentTarget && onClose()}>
      <div className="sticky top-0 z-10 flex items-center justify-between bg-weave pl-3">
        <strong className="text-note">{title}</strong>
        <button type="button" className="tool" aria-label={texts.close} onClick={onClose}><Icon name="close" /></button>
      </div>
      {children}
    </dialog>
  );
}
