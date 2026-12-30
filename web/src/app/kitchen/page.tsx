import { KitchenTable } from "@/components/kitchen-table";
import { PageHead } from "@/components/page-head";
import { fact } from "@/lib/data/db";
import { GAME, pageMetadata } from "@/lib/site";
import type { Kitchen } from "@/lib/types";

export const metadata = pageMetadata({
  title: "Felyne Kitchen: meals and skill chances",
  description: `What every meal in the ${GAME} kitchen does, and the exact chance of all 28 Felyne skills, with what each does and how rare it is.`,
  path: "/kitchen/",
});

export default function KitchenPage() {
  return (
    <>
      <PageHead title="Felyne Kitchen" path="/kitchen/">
        <p>Point at a food to see what comes of it. The chances are the game's own.</p>
      </PageHead>
      <KitchenTable kitchen={fact<Kitchen>("kitchen")} />
    </>
  );
}
