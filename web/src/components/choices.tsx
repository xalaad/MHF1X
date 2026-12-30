"use client";

import { type ReactNode, useState } from "react";

interface Choice {
  id: string;
  label: ReactNode;
  content: ReactNode;
}

/** A few things of which one shows at a time. All are in the page, so search engines can read them. */
export function Choices({ label, choices }: { label: string; choices: Choice[] }) {
  const [at, setAt] = useState(0);
  return (
    <>
      {choices.length > 1 && (
        <div className="mb-3 flex flex-wrap gap-1" role="group" aria-label={label}>
          {choices.map((choice, i) => <button key={choice.id} type="button" className="choice m-0! flex items-center gap-2" aria-pressed={i === at} onClick={() => setAt(i)}>{choice.label}</button>)}
        </div>
      )}
      {choices.map((choice, i) => <div key={choice.id} hidden={i !== at}>{choice.content}</div>)}
    </>
  );
}
