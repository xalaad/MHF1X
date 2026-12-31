"use client";

import { type Goal, toggleGoal, usePlan } from "@/lib/plan";
import { Icon } from "./icons";
import words from "#locale/hunter.json" with { type: "json" };

const texts = words.planButton;

/** Puts something on the wishlist, or takes it off again. */
export function PlanButton({ goal, className = "" }: { goal: Goal; className?: string }) {
  const planned = usePlan().goals.some((g) => g.key === goal.key);
  return (
    <button type="button" aria-pressed={planned} onClick={() => toggleGoal(goal)} className={`button ${planned ? "quiet" : ""} ${className}`}>
      <Icon name={planned ? "check" : "plus"} className="size-5" />
      {planned ? texts.onYourWishlist : texts.huntForThis}
    </button>
  );
}
