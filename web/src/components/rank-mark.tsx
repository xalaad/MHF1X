import { RANK_TEXT, RANKS } from "@/lib/labels";
import type { Rank } from "@/lib/types";

/** The seal of a rank, in its own colour everywhere on the site. */
export const RankMark = ({ rank, className = "" }: { rank: Rank; className?: string }) => (
  <span className={`rank rank-${rank} ${className}`} title={RANK_TEXT[rank]}>{RANKS[rank]}</span>
);
