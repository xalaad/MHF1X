import { asset } from "@/lib/site";
import { Icon, type IconName } from "./icons";

interface Props {
  src: string | null;
  /** The icon for what the game has no model of, in the colour of its rarity. */
  icon?: IconName;
  rarity?: number;
  size?: number;
  className?: string;
}

/** A small picture of gear beside its name, so it needs no text of its own. */
export function GearPicture({ src, icon = "sword", rarity = 1, size = 48, className = "" }: Props) {
  return (
    <span className={`gear-picture rarity-${rarity} ${className}`} style={{ width: size, height: size }}>
      {src ? <img src={asset(src)} alt="" width={size} height={size} loading="lazy" decoding="async" /> : <Icon name={icon} className="size-3/5" />}
    </span>
  );
}
