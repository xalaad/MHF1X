import type { MetadataRoute } from "next";
import { asset, GAME, NAME } from "@/lib/site";
import words from "#locale/site.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.manifest;

export const dynamic = "force-static";

export default function manifest(): MetadataRoute.Manifest {
  return {
    name: fillIn(texts.nameTheGameMod, { name: NAME, game: GAME }), short_name: NAME, start_url: asset("/"), display: "standalone",
    background_color: "#1b110b", theme_color: "#0f211c",
    icons: [{ src: asset("/game/icon.png"), sizes: "192x192", type: "image/png" }],
  };
}
