const PATHS = {
  search: "M10.5 4a6.5 6.5 0 1 0 0 13 6.5 6.5 0 0 0 0-13M15.5 15.5 21 21",
  hunt: "M3 14c2-6 6-9 11-9l-1 3 6-1-2 3 4 3-5 1 1 5-5-3-4 4-1-4z",
  gear: "M14 4 20 3l-1 6L9 19l-4-4zM4 13l7 7M5 19l-2 2",
  town: "M3 11 12 3l9 8M6 9v11h12V9M10 20v-6h4v6",
  mod: "M12 3l2.6 5.6 6 .7-4.4 4.2 1.2 6L12 16.6 6.6 19.5l1.2-6L3.4 9.3l6-.7z",
  plan: "M5 3h14v18l-3-2-4 2-4-2-3 2zM8.5 8.5l1.5 1.5 2.5-3M8.5 14l1.5 1.5 2.5-3M15 9h1M15 14h1",
  music: "M9 18V5l11-2v13M9 18a3 2.5 0 1 1-1-2M20 16a3 2.5 0 1 1-1-2",
  silent: "M9 18V5l11-2v13M9 18a3 2.5 0 1 1-1-2M20 16a3 2.5 0 1 1-1-2M3 3l18 18",
  close: "M5 5l14 14M19 5 5 19",
  back: "M14 5l-7 7 7 7",
  next: "M10 5l7 7-7 7",
  plus: "M12 5v14M5 12h14",
  minus: "M5 12h14",
  check: "M4 12.5 9.5 18 20 6",
  head: "M5 19v-7a7 7 0 0 1 14 0v7l-4 1v-6H9v6zM12 5V2",
  chest: "M8 4 3 7l2 5 2-1v9h10v-9l2 1 2-5-5-3-4 3z",
  arms: "M8 3h7v8l3 3-2 7H9l-3-6 2-3zM8 8h7",
  waist: "M4 6h16v4l1 9-6 1-3-6-3 6-6-1 1-9zM10 6v4h4V6",
  legs: "M7 3h10l-1 10 3 6v2h-6v-9h-2v9H5v-2l3-6z",
  item: "M9 4h6l-1 4c4 2 6 5 6 8 0 3-2 4-8 4s-8-1-8-4c0-3 2-6 6-8zM9 8h6",
  menu: "M4 6h16M4 12h16M4 18h16",
  sword: "M20 3 9 14M20 3l-1 5L10 17l-3-3 8-10zM5 13l6 6M7.5 16.5 4 20",
} as const;

export type IconName = keyof typeof PATHS;

export function Icon({ name, className = "size-6" }: { name: IconName; className?: string }) {
  return (
    <svg viewBox="0 0 24 24" className={className} fill="none" stroke="currentColor" strokeWidth="1.9"
      strokeLinejoin="round" strokeLinecap="round" aria-hidden="true">
      <path d={PATHS[name]} />
    </svg>
  );
}

/** GitHub's own mark, filled unlike the others. */
export function GitHub({ className = "size-6" }: { className?: string }) {
  return (
    <svg viewBox="0 0 16 16" className={className} fill="currentColor" aria-hidden="true">
      <path d="M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38 0-.19-.01-.82-.01-1.49-2.01.37-2.53-.49-2.69-.94-.09-.23-.48-.94-.82-1.13-.28-.15-.68-.52-.01-.53.63-.01 1.08.58 1.23.82.72 1.21 1.87.87 2.33.66.07-.52.28-.87.51-1.07-1.78-.2-3.64-.89-3.64-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82a7.7 7.7 0 0 1 4 0c1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48 0 1.07-.01 1.93-.01 2.2 0 .21.15.46.55.38A8.01 8.01 0 0 0 16 8c0-4.42-3.58-8-8-8" />
    </svg>
  );
}
