import type { Feature, Shots } from "@/data/features";
import { asset } from "@/lib/site";
import { Icon } from "./icons";
import words from "#locale/features.json" with { type: "json" };

const texts = words.featureArt;

const COLOURS = { note: "text-note", jade: "text-jade", most: "text-most", dust: "text-dust", ember: "text-ember", lit: "lit", none: "" };

const FROM = { game: texts.capturedInTheGame, window: texts.mhxOnWindowsWithMade, phone: texts.mhxOnAndroidWithMade };

/** Where the picture of a feature comes from. */
export function artSource({ art, note }: Feature) {
  return "shots" in art ? FROM[art.kind] + (note ? `, ${note}` : "") : texts.drawnNotACapture;
}

/** The picture of a feature, always 16 to 9. A big one keeps what is drawn at a readable size. */
export function FeatureArt({ of: { art, card }, big }: { of: Feature; big?: boolean }) {
  return (
    <div className="art" aria-hidden="true">
      {"shots" in art ? <Pictures art={art} /> : <div className={`@container ${big ? "art-card" : "size-full"}`}>{draw(art, card)}</div>}
    </div>
  );
}

function Pictures({ art: { shots, kind } }: { art: Shots }) {
  return <div className={`art-${kind}`}>{shots.map((file) => <img key={file} src={asset(`/screens/${file}`)} alt="" loading="lazy" />)}</div>;
}

function draw(art: Exclude<Feature["art"], Shots>, card: Feature["card"]) {
  if ("pictures" in art) {
    return (
      <div className="flex size-full items-center justify-center bg-[radial-gradient(#2c4a40,#0b1814_75%)] p-[4%]">
        {art.pictures.map((src) => <img key={src} src={asset(src)} alt="" loading="lazy" className="h-full min-w-0 flex-1 object-contain" />)}
      </div>
    );
  }
  if ("scene" in art) return SCENES[art.scene];
  return (
    <div className="flex size-full flex-col text-[6.6cqw] leading-tight">
      <p className="bar-title px-[4%]! py-[2%]!">{card!.title}</p>
      {card!.lines.map(([text, value], i) => (
        <p key={i} className={`flex justify-between gap-2 px-[4%] py-[1.6%] whitespace-nowrap ${COLOURS[art.colours[i] ?? "none"]}`}><span className="truncate">{text}</span><span>{value}</span></p>
      ))}
    </div>
  );
}

const SCENES = {
  damage: (
    <div className="numbers relative size-full bg-[radial-gradient(#2c4a40,#0b1814_75%)] font-bold [text-shadow:0_2px_0_#000]">
      <img src={asset("/game/monsters/rathalos-small.webp")} alt="" loading="lazy" className="size-full object-contain opacity-80" />
      <span className="absolute top-[45%] left-[8%] text-[13cqw] text-most">48</span>
      <span className="absolute top-[12%] left-[34%] text-[9cqw] text-some">15</span>
      <span className="absolute top-[58%] left-[46%] text-[10cqw] text-much">27</span>
      <span className="absolute top-[24%] right-[10%] text-[8cqw] text-[#e79ac0]">+12</span>
    </div>
  ),
  fps: (
    <div className="flex size-full flex-col justify-center gap-[8%] px-[6%] text-[8cqw]">
      <span className="fps-track fps-30">30</span>
      <span className="fps-track text-jade">60</span>
    </div>
  ),
  gather: (
    <div className="grid size-full place-items-center">
      <span className="hold grid size-[34cqw] place-items-center rounded-full"><span className="size-[17cqw] rounded-full border-[1.6cqw] border-[#ff8a6a]" /></span>
    </div>
  ),
  angle: (
    <svg viewBox="0 0 160 90" className="size-full" fontSize="9" fill="#f4efdf">
      {[[32.5, "#1d4d37"], [29, "#2a6b4a"], [25, "#14893a"]].map(([half, colour]) => {
        const across = Math.tan((Number(half) * Math.PI) / 180) * 74;
        return <path key={half} d={`M80 84 L${80 - across} 10 H${80 + across}Z`} fill={String(colour)} stroke="#7cc36a" />;
      })}
      <text x="72" y="30">50°</text><text x="43" y="18">58°</text><text x="16" y="12">65°</text>
    </svg>
  ),
  buttons: (
    <div className="flex size-full items-center justify-center gap-[10%] text-[#8de0b4]">
      <svg viewBox="0 0 40 40" className="w-[26%]" fill="#0a1310" stroke="currentColor" strokeWidth="3"><circle cx="20" cy="20" r="18" stroke="#465552" /><path d="M20 10 29 27H11z" /></svg>
      <svg viewBox="0 0 40 40" className="w-[26%] text-[#ff8a6a]" fill="#0a1310" stroke="currentColor" strokeWidth="3"><circle cx="20" cy="20" r="18" stroke="#465552" /><circle cx="20" cy="20" r="9" /></svg>
      <Icon name="check" className="size-[20cqw] text-jade" />
    </div>
  ),
};
