"use client";

import Link from "next/link";
import words from "#locale/site.json" with { type: "json" };

const texts = words.error;

/** Instead of a page that failed. The menus stay. */
export default function Failure({ reset }: { reset: () => void }) {
  return (
    <section className="panel mx-auto mt-16 max-w-lg" role="alert">
      <h1 className="bar-title">{texts.somethingWentWrongHere}</h1>
      <div className="p-5">
        <p>{texts.thisPageStoppedWorkingNothing}</p>
        <div className="mt-5 flex flex-wrap gap-2">
          <button type="button" className="button" onClick={reset}>{texts.tryAgain}</button>
          <Link href="/" className="button quiet">{texts.toTheFirstPage}</Link>
        </div>
      </div>
    </section>
  );
}
