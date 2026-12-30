"use client";

import Link from "next/link";
import type { MouseEvent, ReactNode } from "react";
import type { ItemName } from "@/lib/types";
import { showItem } from "./item-sheet";

/** Opens the item over the page. With a modifier key, or without scripts, it goes to the item's own page. */
export function ItemLink({ item, className = "link", children }: { item: ItemName; className?: string; children?: ReactNode }) {
  function open(event: MouseEvent) {
    if (event.button || event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
    event.preventDefault();
    showItem(item.id);
  }
  return <Link href={`/items/${item.slug}/`} prefetch={false} onClick={open} className={className}>{children ?? item.name}</Link>;
}
