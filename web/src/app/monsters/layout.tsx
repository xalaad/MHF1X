import type { ReactNode } from "react";
import { MonsterStrip } from "@/components/monster-strip";
import { monsterLines } from "@/lib/data/monsters";

export default function MonstersLayout({ children }: { children: ReactNode }) {
  return <><MonsterStrip monsters={monsterLines()} />{children}</>;
}
