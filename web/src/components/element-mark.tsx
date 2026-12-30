const COLOURS: Record<string, string> = { fire: "#ff7a4d", water: "#6fb0ff", thunder: "#ffe96b", dragon: "#e06aa8" };
const SHAPES: Record<string, string> = {
  fire: "M8 1c1 3 5 5 5 9a5 5 0 0 1-10 0c0-2 1-3 2-4 0 2 1 2 1 2 1-2 0-4 2-7z",
  water: "M8 1c3 4 5 6 5 9a5 5 0 0 1-10 0c0-3 2-5 5-9z",
  thunder: "M10 1 3 9h4l-2 6 8-9H9z",
  dragon: "M2 2c5 1 6 3 6 5 0-2 1-4 6-5-1 6-3 9-6 13C5 11 3 8 2 2z",
};

/** The sign of an element. Its name always stands beside it. */
export const ElementMark = ({ name }: { name: string }) => (
  <svg viewBox="0 0 16 16" className="size-4 shrink-0" fill={COLOURS[name]} aria-hidden="true"><path d={SHAPES[name]} /></svg>
);
