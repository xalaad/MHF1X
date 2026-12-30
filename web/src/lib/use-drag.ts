import { type MouseEvent, type PointerEvent, type RefObject, useRef } from "react";

/** Lets the mouse drag a box that scrolls, as fingers can anyway. Spread the result on the box. */
export function useDrag(box: RefObject<HTMLElement | null>) {
  const drag = useRef<{ x: number; y: number; left: number; top: number; far: boolean } | null>(null);
  return {
    onPointerDown(event: PointerEvent) {
      if (event.pointerType !== "mouse" || event.button) return;
      const { scrollLeft, scrollTop } = box.current!;
      drag.current = { x: event.clientX, y: event.clientY, left: scrollLeft, top: scrollTop, far: false };
    },
    onPointerMove(event: PointerEvent) {
      const from = drag.current;
      if (!from || !event.buttons) return;
      const [x, y] = [event.clientX - from.x, event.clientY - from.y];
      if (!from.far && Math.abs(x) + Math.abs(y) < 6) return;
      from.far = true;
      box.current!.scrollTo({ left: from.left - x, top: from.top - y, behavior: "instant" });
    },
    onPointerUp: () => { setTimeout(() => { drag.current = null; }); },
    /** The end of a drag is no click on a link. */
    onClickCapture(event: MouseEvent) { if (drag.current?.far) event.preventDefault(); },
  };
}
