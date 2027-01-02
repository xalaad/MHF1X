"use client";

import { useEffect, useRef, useState } from "react";
import { DEFAULTS, GROUPS } from "@/lib/options";
import { Icon } from "./icons";
import words from "#locale/patcher.json" with { type: "json" };

const texts = words.patcher;

/** Every setting of the mod, in the groups of its Options screen in the game. */
export function PatchSettings({ values, onChange, onClose }: { values: readonly number[]; onChange: (values: readonly number[]) => void; onClose: () => void }) {
  const dialog = useRef<HTMLDialogElement>(null);
  const [at, setAt] = useState(0);
  const group = GROUPS[at];
  const changed = (ids: { id: number }[]) => ids.some(({ id }) => values[id] !== DEFAULTS[id]);

  useEffect(() => { dialog.current?.showModal(); }, []);

  return (
    <dialog ref={dialog} className="tuning panel" aria-labelledby="tuning" onClose={onClose} onClick={(event) => event.target === event.currentTarget && dialog.current?.close()}>
      <div className="tuning-head">
        <h2 id="tuning" className="carved text-2xl">{texts.settings}</h2>
        <button type="button" className="shut" onClick={() => dialog.current?.close()}>{texts.close}<Icon name="close" className="size-4" /></button>
      </div>
      <div className="tuning-body">
        <div className="tuning-groups">
          {GROUPS.map(({ name, settings }, i) => (
            <button key={name} type="button" className="choice" aria-pressed={i === at} onClick={(event) => { setAt(i); event.currentTarget.scrollIntoView({ block: "nearest", inline: "center" }); }}>{name}{changed(settings) && <i aria-hidden />}</button>
          ))}
        </div>
        <div className="tuning-list" key={group.name}>
          <p className="text-dust">{group.about}</p>
          {group.settings.map(({ id, name, help, options }) => (
            <fieldset key={id}>
              <legend>{name}{changed([{ id }]) && <i aria-hidden />}</legend>
              <p>{help}</p>
              <div>
                {options.map((option, value) => (
                  <label key={option} className="tuning-option">
                    <input type="radio" name={`setting-${id}`} checked={values[id] === value} onChange={() => onChange(values.map((old, n) => (n === id ? value : old)))} />
                    <span>{option}</span>
                  </label>
                ))}
              </div>
            </fieldset>
          ))}
        </div>
      </div>
      <div className="tuning-foot">
        <p className="text-dust">{texts.allOfThese}</p>
        <button type="button" className="button quiet" disabled={!changed(GROUPS.flatMap(({ settings }) => settings))} onClick={() => onChange(DEFAULTS)}>{texts.backToDefaults}</button>
        <button type="button" className="button" onClick={() => dialog.current?.close()}>{texts.done}</button>
      </div>
    </dialog>
  );
}
