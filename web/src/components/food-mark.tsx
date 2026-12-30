const FOODS: [colour: string, path: string][] = [
  ["#e58a6a", "M5 19l3-3M4 17l3 3M8 16c-3-4 0-11 6-12 5 0 7 4 5 8-2 5-8 7-11 4zM12 8c2-1 4 0 4 2"],
  ["#8fd07a", "M12 21C7 18 5 13 7 8c2 1 4 3 5 6 1-3 3-5 5-6 2 5 0 10-5 13zM12 14V4M9 7l3-3 3 3"],
  ["#7fc0ef", "M3 12c4-6 11-6 15 0-4 6-11 6-15 0zM18 12l4-4v8zM7.5 11h.1M12 8c1.5 2.500 1.500 5.500 0 8"],
  ["#e9c86a", "M12 21V9M12 9c-2-2-2-4 0-6 2 2 2 4 0 6zM12 14c-3 0-5-2-5-5 3 0 5 2 5 5zM12 14c3 0 5-2 5-5-3 0-5 2-5 5zM12 19c-3 0-5-2-5-5M12 19c3 0 5-2 5-5"],
  ["#d9d15c", "M10 3h4v4l3 4v10H7V11l3-4zM7 14h10M12 16.500v2"],
  ["#f1efe6", "M8 3h8v4l2 4v10H6V11l2-4zM8 7h8M6 14c3-2 5 2 12 0"],
  ["#f0a35c", "M5 8h11v13H5zM16 11h3v6h-3M5 8c0-3 3-4 5-3 2-2 6-1 6 3M9 12v5M12 12v5"],
];

/** The sign of a food group, by its number in the game. */
export function FoodMark({ group, className = "size-9" }: { group: number; className?: string }) {
  const [colour, path] = FOODS[group];
  return <svg viewBox="0 0 24 24" className={className} fill={`${colour}38`} stroke={colour} strokeWidth="1.6" strokeLinejoin="round" strokeLinecap="round" aria-hidden="true"><path d={path} /></svg>;
}

const FURS = ["#e8dcc0", "#d99a5b", "#9fb0bd", "#7d6a5c", "#f0c987"];

export const CatMark = ({ fur, className = "size-9" }: { fur: number; className?: string }) => (
  <svg viewBox="0 0 24 24" className={className} aria-hidden="true">
    <path fill={FURS[fur % FURS.length]} stroke="#20130b" strokeWidth="1" strokeLinejoin="round" d="M4 3l5 3.500h6L20 3l1 10c0 5-4 8-9 8s-9-3-9-8z" />
    <path fill="none" stroke="#20130b" strokeWidth="1.400" strokeLinecap="round" d="M8 11v2M16 11v2M10.500 16c.8 1 1.500 0 1.500-1 0 1 .7 2 1.500 1M2 14l4 .5M22 14l-4 .5" />
  </svg>
);
