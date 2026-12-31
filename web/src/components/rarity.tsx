const ALL = [1, 2, 3, 4, 5, 6, 7];

/** The rarity as a small plate in its colour. */
export const RarityMark = ({ rarity, className = "" }: { rarity: number; className?: string }) =>
  <span className={`rarity-${rarity} rarity-mark numbers ${className}`} title={`Rarity ${rarity}`}><span className="sr-only">Rarity </span><span aria-hidden="true">R</span>{rarity}</span>;

interface Props {
  /** The rarities of all there is, to leave out those without anything. */
  of: number[];
  value: number | null;
  onChange: (rarity: number | null) => void;
}

/** One touch shows only that rarity, another one everything again. */
export function RarityFilter({ of, value, onChange }: Props) {
  return (
    <div className="flex items-stretch gap-1 pb-2" role="group" aria-label="Rarity">
      <span className="shrink-0 self-center pr-1 text-base text-dust max-xs:sr-only">Rarity</span>
      {ALL.map((rarity) => {
        const count = of.filter((r) => r === rarity).length;
        return (
          <button key={rarity} type="button" className={`rarity-${rarity} rarity-pick numbers`} disabled={!count} aria-pressed={value === rarity} aria-label={`Rarity ${rarity}: ${count}`}
            onClick={() => onChange(value === rarity ? null : rarity)}><strong>{rarity}</strong><small>{count}</small></button>
        );
      })}
    </div>
  );
}
