const COLOURS: Record<string, string> = { fire: "#ff7a4d", water: "#7fd6c0", thunder: "#ffe96b", dragon: "#e06aa8", poison: "#c79bff", paralysis: "#ffd642", sleep: "#c4e8b8" };
const SHAPES: Record<string, string> = {
  fire: "M8 1c1 3 5 5 5 9a5 5 0 0 1-10 0c0-2 1-3 2-4 0 2 1 2 1 2 1-2 0-4 2-7z",
  water: "M8 1c3 4 5 6 5 9a5 5 0 0 1-10 0c0-3 2-5 5-9z",
  thunder: "M10 1 3 9h4l-2 6 8-9H9z",
  dragon: "M2 2c5 1 6 3 6 5 0-2 1-4 6-5-1 6-3 9-6 13C5 11 3 8 2 2z",
  poison: "M6 1h4v3l3 5a4 4 0 0 1-4 6H7a4 4 0 0 1-4-6l3-5z",
  paralysis: "M8 0l1.6 5L15 3l-3.4 4.3L16 10l-5.2.2L11 16l-3-4.6L5 16l.2-5.8L0 10l4.4-2.7L1 3l5.4 2z",
  sleep: "M2 2h8v2L5.5 9H10v2H2V9l4.5-5H2zM10 9h5v1.6L12.4 13H15v2h-5v-1.6l2.6-2.4H10z",
};

/** The sign of an element or an ailment. Its name always stands beside it. */
export const ElementMark = ({ name }: { name: string }) => (
  <svg viewBox="0 0 16 16" className="size-4 shrink-0" fill={COLOURS[name]} aria-hidden="true"><path d={SHAPES[name]} /></svg>
);
