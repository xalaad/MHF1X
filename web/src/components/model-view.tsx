"use client";

import { type KeyboardEvent, type PointerEvent, type ReactNode, useEffect, useRef, useState } from "react";
import { asset } from "@/lib/site";
import { type Colour, type Company, Viewer } from "@/lib/viewer";
import words from "#locale/monsters.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.modelView;

interface Props {
  /** The files of the models, without their endings. They are drawn together. */
  models: string[];
  label: string;
  /** The first look at it, in radians: around, and from above. */
  turn?: number;
  tilt?: number;
  bounds?: { low: number[]; high: number[] };
  /** Who stands beside it, for its size. */
  company?: Company;
  /** Colours by row of the hitzone table; the natural look without. */
  paint?: Map<number, Colour> | null;
  chosen?: number | null;
  onPick?: (row: number | null) => void;
  /** Shown until the model is there, and instead of it in browsers without WebGL. */
  poster?: ReactNode;
  className?: string;
}

const SWAY = 0.22;
const SPEED = 0.01; // radians for each pixel
const STEEPEST = 1.2;

/** A model of the game that can be turned with a finger, the mouse or the arrow keys. */
export function ModelView({ models, label, turn = 0, tilt = 0, bounds, company, paint = null, chosen = null, onPick, poster, className = "" }: Props) {
  const canvas = useRef<HTMLCanvasElement>(null);
  const viewer = useRef<Viewer>(null);
  const touched = useRef(false);
  const drag = useRef<{ x: number; y: number; far: number } | null>(null);
  const [state, setState] = useState<"loading" | "ready" | "failed">("loading");
  const wanted = models.join(" ");

  useEffect(() => {
    let made: Viewer;
    try {
      made = new Viewer(canvas.current!);
    } catch {
      setState("failed");
      return;
    }
    viewer.current = made;
    made.view = { turn, tilt, zoom: 1 };
    const sized = new ResizeObserver(() => made.draw());
    sized.observe(canvas.current!);

    // Until somebody turns it, it sways a little, but only while it can be seen
    let frame = 0;
    const still = matchMedia("(prefers-reduced-motion: reduce)").matches;
    const sway = (now: number) => {
      if (touched.current) return;
      made.view.turn = turn + Math.sin(now / 2600) * SWAY;
      made.draw();
      frame = requestAnimationFrame(sway);
    };
    const seen = new IntersectionObserver(([entry]) => {
      cancelAnimationFrame(frame);
      if (entry.isIntersecting && !still) frame = requestAnimationFrame(sway);
    });
    seen.observe(canvas.current!);
    return () => {
      cancelAnimationFrame(frame);
      sized.disconnect();
      seen.disconnect();
      viewer.current = null;
      made.close();
    };
  }, [turn, tilt]);

  useEffect(() => {
    viewer.current?.show(wanted.split(" ").map(asset), bounds, company && { ...company, paths: company.paths.map(asset) })
      .then((shown) => shown && setState("ready"))
      .catch(() => setState((now) => (now === "ready" ? now : "failed")));
  }, [wanted, bounds, company, turn, tilt]);

  useEffect(() => viewer.current?.colour(paint, chosen), [paint, chosen, state]);

  function rotate(across: number, up: number) {
    const made = viewer.current;
    if (!made) return;
    touched.current = true;
    made.view.turn += across * SPEED;
    made.view.tilt = Math.max(-STEEPEST, Math.min(STEEPEST, made.view.tilt + up * SPEED));
    made.draw();
  }

  function down(event: PointerEvent) {
    drag.current = { x: event.clientX, y: event.clientY, far: 0 };
    event.currentTarget.setPointerCapture(event.pointerId);
  }

  function move(event: PointerEvent) {
    const from = drag.current;
    if (!from) return;
    const [x, y] = [event.clientX - from.x, event.clientY - from.y];
    drag.current = { x: event.clientX, y: event.clientY, far: from.far + Math.abs(x) + Math.abs(y) };
    if (drag.current.far > 4) rotate(x, event.pointerType === "touch" ? 0 : y);
  }

  function up(event: PointerEvent) {
    if (drag.current && drag.current.far <= 4) onPick?.(viewer.current?.rowAt(event.clientX, event.clientY) ?? null);
    drag.current = null;
  }

  function key(event: KeyboardEvent) {
    const step = { ArrowLeft: [-20, 0], ArrowRight: [20, 0], ArrowUp: [0, -20], ArrowDown: [0, 20] }[event.key];
    if (!step) return;
    event.preventDefault();
    rotate(step[0], step[1]);
  }

  return (
    <div className={`relative ${className}`}>
      {state !== "ready" && <div className={`absolute inset-0 grid place-items-center ${state === "loading" && !poster ? "shimmer" : ""}`}>{poster}</div>}
      <canvas ref={canvas} role="img" tabIndex={0} aria-label={fillIn(texts.labelTurnItWithThe, { label })} hidden={state === "failed"}
        onPointerDown={down} onPointerMove={move} onPointerUp={up} onPointerCancel={() => { drag.current = null; }} onKeyDown={key}
        className={`absolute inset-0 size-full cursor-grab touch-pan-y transition-opacity duration-300 active:cursor-grabbing ${state === "ready" ? "" : "opacity-0"}`} />
    </div>
  );
}
