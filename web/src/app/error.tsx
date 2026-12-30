"use client";

import Link from "next/link";

/** Instead of a page that failed. The menus stay. */
export default function Failure({ reset }: { reset: () => void }) {
  return (
    <section className="panel mx-auto mt-16 max-w-lg" role="alert">
      <h1 className="bar-title">Something went wrong here</h1>
      <div className="p-5">
        <p>This page stopped working. Nothing of yours is lost.</p>
        <div className="mt-5 flex flex-wrap gap-2">
          <button type="button" className="button" onClick={reset}>Try again</button>
          <Link href="/" className="button quiet">To the first page</Link>
        </div>
      </div>
    </section>
  );
}
