"use client";

import { type KeyboardEvent, type ReactNode, useId, useRef, useState } from "react";

export interface Tab {
  id: string;
  label: string;
  content: ReactNode;
}

interface Props {
  label: string;
  tabs: Tab[];
  /** For who needs to know which one is open. */
  onChoose?: (id: string) => void;
  className?: string;
}

/** The tabs of the game's menus. Every panel is in the page, so search engines can read them all. */
export function Tabs({ label, tabs, onChoose, className = "panel" }: Props) {
  const [chosen, setChosen] = useState(0);
  const list = useRef<HTMLDivElement>(null);
  const prefix = useId();
  const choose = (i: number) => { setChosen(i); onChoose?.(tabs[i].id); };

  function move(event: KeyboardEvent) {
    const step = { ArrowRight: 1, ArrowLeft: -1 }[event.key];
    if (!step) return;
    event.preventDefault();
    const next = (chosen + step + tabs.length) % tabs.length;
    choose(next);
    (list.current?.children[next] as HTMLElement).focus();
  }

  return (
    <div className={className}>
      <div ref={list} role="tablist" aria-label={label} onKeyDown={move} className="scroll-row border-b border-slate">
        {tabs.map((tab, i) => (
          <button key={tab.id} type="button" role="tab" id={`${prefix}${tab.id}-tab`} aria-controls={prefix + tab.id}
            aria-selected={i === chosen} tabIndex={i === chosen ? 0 : -1} onClick={() => choose(i)}
            className="row w-auto shrink-0 px-3 whitespace-nowrap">
            {tab.label}
          </button>
        ))}
      </div>
      {tabs.map((tab, i) => (
        <div key={tab.id} role="tabpanel" id={prefix + tab.id} aria-labelledby={`${prefix}${tab.id}-tab`} hidden={i !== chosen}
          className="p-3">
          {tab.content}
        </div>
      ))}
    </div>
  );
}
