/** Lines that shimmer in the shape of a list while it is on its way. */
export function ListShimmer({ lines = 6, picture = false }: { lines?: number; picture?: boolean }) {
  return (
    <div aria-busy="true" aria-label="Loading" role="status">
      {Array.from({ length: lines }, (_, i) => (
        <div key={i} className="flex min-h-12 items-center gap-3 border-b border-weave-light px-3 py-1.5">
          {picture && <span className="shimmer size-10 shrink-0" />}
          <span className="shimmer h-4" style={{ width: `${62 - ((i * 17) % 34)}%` }} />
          <span className="shimmer ml-auto h-4 w-10" />
        </div>
      ))}
    </div>
  );
}

export function Failed({ again }: { again: () => void }) {
  return (
    <div role="alert" className="p-5 text-center">
      <p>This could not be loaded. Check your connection.</p>
      <button type="button" className="button quiet mt-3" onClick={again}>Try again</button>
    </div>
  );
}
