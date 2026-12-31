"use client";

import { useRef } from "react";
import { Icon } from "./icons";
import words from "#locale/site.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.find;

interface Props {
  label: string;
  value: string;
  onChange: (value: string) => void;
  placeholder?: string;
  /** How many fit, shown at the end while something is typed. */
  count?: number;
  className?: string;
}

/** The search field of every list: a lens that lights up, how many are found, and a cross to empty it. Escape empties it too. */
export function Find({ label, value, onChange, placeholder = label, count, className = "" }: Props) {
  const field = useRef<HTMLInputElement>(null);
  return (
    <label className={`find ${className}`}>
      <Icon name="search" className="size-5 shrink-0" />
      <input ref={field} type="text" inputMode="search" enterKeyHint="search" role="searchbox" value={value} onChange={(e) => onChange(e.target.value)} aria-label={label} placeholder={placeholder}
        autoComplete="off" spellCheck={false} onKeyDown={(event) => { if (event.key === "Escape" && value) { event.preventDefault(); onChange(""); } }} />
      {value && count !== undefined && <span className={`numbers px-1 font-bold ${count ? "text-note" : "text-most"}`} role="status" aria-label={fillIn(texts.countFound, { count })}>{count}</span>}
      {value && <button type="button" className="tool -mr-2.5" aria-label={texts.emptyTheSearch} onClick={() => { onChange(""); field.current!.focus(); }}><Icon name="close" className="size-4" /></button>}
    </label>
  );
}
