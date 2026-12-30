import { asset } from "@/lib/site";
import type { ItemName } from "@/lib/types";

const ICONS = 39;
const TINTS = 11;

/** An item's own icon from the game, in its colour, in a leather slot. None is an empty slot. */
export const ItemIcon = ({ item, size = 24 }: { item: Pick<ItemName, "icon" | "tint"> | null; size?: number }) => (
  <span aria-hidden="true" className="slot" style={{ width: size + 8, height: size + 8 }}>
    {item && <span style={{
      width: size, height: size, imageRendering: "pixelated", backgroundImage: `url(${asset("/game/items.png")})`,
      backgroundSize: `${ICONS * size}px ${TINTS * size}px`, backgroundPosition: `${-item.icon * size}px ${-item.tint * size}px`,
    }} />}
  </span>
);
