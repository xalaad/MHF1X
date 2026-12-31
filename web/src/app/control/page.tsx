import type { Metadata } from "next";
import { headers } from "next/headers";
import { notFound } from "next/navigation";
import { ControlRoom } from "@/components/control-room";
import { allowed } from "@/lib/data/control";
import words from "#locale/control.json" with { type: "json" };

const texts = words.control;

export const metadata: Metadata = { title: texts.control, robots: { index: false, follow: false } };

/** Not linked anywhere, and not there at all on a public server. */
export default async function ControlPage() {
  if (!allowed((await headers()).get("host"))) notFound();
  return <><h1 className="carved py-4 text-3xl">{texts.control}</h1><ControlRoom /></>;
}
