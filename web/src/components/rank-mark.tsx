import { plural, RANK_TEXT, RANKS } from "@/lib/labels";
import type { Rank } from "@/lib/types";

/** The seal of a rank, in its own colour everywhere on the site. With the stars of a quest it says where to find it. */
export const RankMark = ({ rank, stars, className = "" }: { rank: Rank; stars?: number; className?: string }) => (
  <span className={`rank rank-${rank} ${className}`} title={RANK_TEXT[rank]}>
    {RANKS[rank]}{stars ? <span className="numbers" aria-label={plural(stars, "star")}> {stars}★</span> : null}
  </span>
);
