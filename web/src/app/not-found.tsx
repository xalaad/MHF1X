import type { Metadata } from "next";
import Link from "next/link";

export const metadata: Metadata = { title: "Page not found", robots: { index: false } };

export default function NotFound() {
  return (
    <section className="panel mx-auto mt-16 max-w-lg">
      <h1 className="bar-title">Quest failed</h1>
      <div className="p-5">
        <p>There is no page at this address.</p>
        <Link href="/quests/" className="button mt-5">Back to the quest board</Link>
      </div>
    </section>
  );
}
