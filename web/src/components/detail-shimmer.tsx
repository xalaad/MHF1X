import { ListShimmer } from "./states";

/** The shape of a page with a title and a panel, while the server works on it. */
export function DetailShimmer() {
  return (
    <div className="pt-4" aria-busy="true">
      <span className="shimmer h-10 w-64 max-w-full" />
      <div className="panel mt-5"><ListShimmer lines={9} /></div>
    </div>
  );
}
