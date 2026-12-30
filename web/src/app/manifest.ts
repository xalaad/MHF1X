import type { MetadataRoute } from "next";
import { asset, GAME, NAME } from "@/lib/site";

export const dynamic = "force-static";

export default function manifest(): MetadataRoute.Manifest {
  return {
    name: `${NAME}, the ${GAME} mod`, short_name: NAME, start_url: asset("/"), display: "standalone",
    background_color: "#1b110b", theme_color: "#0f211c",
    icons: [{ src: asset("/game/icon.png"), sizes: "192x192", type: "image/png" }],
  };
}
