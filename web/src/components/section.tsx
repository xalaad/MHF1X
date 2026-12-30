import type { ReactNode } from "react";

export function Section({ title, children }: { title: string; children: ReactNode }) {
  return (
    <section className="mt-8">
      <h2 className="carved mb-3 text-2xl">{title}</h2>
      {children}
    </section>
  );
}
