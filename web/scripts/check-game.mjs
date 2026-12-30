// The pages are made from the game's data, which is not in the repository.
import { existsSync } from "node:fs";

const needed = ["data/mhf1.db", "public/game/theme.mp3"];
const missing = () => needed.some((file) => !existsSync(file));

if (missing() && process.env.VERCEL) await (await import("./game-data.mjs")).fetchGame();
if (missing()) {
  console.error("The game's data is missing. Make it from your own ISO first, in the project's folder:\n\n" +
    "    python scripts/export_web.py your_game.iso\n");
  process.exit(1);
}
