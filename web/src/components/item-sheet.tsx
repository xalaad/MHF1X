"use client";

import { usePathname } from "next/navigation";
import { useEffect, useRef, useState } from "react";
import type { ItemDetails } from "@/lib/types";
import { useAnswer } from "@/lib/use-answer";
import { Icon } from "./icons";
import { ItemView } from "./item-view";
import { Failed, ListShimmer } from "./states";
import words from "#locale/items.json" with { type: "json" };

const texts = words.itemSheet;

const CHANGED = "item-shown";
const PLACE = /^#item-(\d+)$/;
let deep = 0; // how many items were opened over each other: closing goes back over all of them

/** Opens an item over the page. It has its own step in the history, so Back closes it. */
export function showItem(id: number) {
  if (location.hash === `#item-${id}`) return;
  history.pushState(null, "", `#item-${id}`);
  deep++;
  dispatchEvent(new Event(CHANGED));
}

export function ItemSheet() {
  const dialog = useRef<HTMLDialogElement>(null);
  const [id, setId] = useState<string | null>(null);
  const path = usePathname();
  const { data, failed, slow, again } = useAnswer<ItemDetails>(id && `/api/items/${id}/`);

  useEffect(() => {
    const look = () => {
      const shown = PLACE.exec(location.hash)?.[1] ?? null;
      if (!shown) deep = 0;
      setId(shown);
    };
    look();
    for (const name of [CHANGED, "popstate"]) addEventListener(name, look);
    return () => [CHANGED, "popstate"].forEach((name) => removeEventListener(name, look));
  }, [path]);

  useEffect(() => {
    if (id && !dialog.current?.open) dialog.current?.showModal();
    if (!id) dialog.current?.close();
    dialog.current?.scrollTo(0, 0);
  }, [id]);

  function close() {
    if (!id) return;
    if (deep) history.go(-deep);
    else {
      history.replaceState(null, "", location.pathname + location.search);
      setId(null);
    }
  }

  const ready = data && String(data.id) === id ? data : null;
  return (
    <dialog ref={dialog} className="sheet from-side panel" aria-label={ready?.name ?? texts.item} onClose={close}
      onClick={(event) => event.target === event.currentTarget && close()}>
      <div className="sticky top-0 z-10 flex items-center justify-between bg-weave pl-3">
        <h2 className="carved min-w-0 truncate text-2xl">{ready?.name ?? "…"}</h2>
        <button type="button" className="shut" onClick={close}>{texts.close}<Icon name="close" className="size-4" /></button>
      </div>
      {failed ? <Failed again={again} /> : ready ? <ItemView item={ready} short /> : slow && <ListShimmer lines={8} />}
    </dialog>
  );
}
