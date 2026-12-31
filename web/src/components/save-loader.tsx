"use client";

import { type DragEvent, useRef, useState } from "react";
import { keepHunter } from "@/lib/hunter";
import { type Hunter, readHunters, readWishes, type Wish } from "@/lib/save";
import words from "#locale/hunter.json" with { type: "json" };
import { fillIn } from "@/lib/text";
import { richText } from "@/lib/rich-text";

const texts = words.saveLoader;

const [SAVE, WISHLIST] = ["MHPSP.BIN", "MHF1XWSH.BIN"];
const MOST = 1 << 20; // bytes: neither file is that big

/** Takes the save, and the mod's wishlist if it is there. Both are read here and go nowhere. */
export function SaveLoader({ loaded, onWishes }: { loaded: boolean; onWishes: (wishes: Wish[]) => void }) {
  const files = useRef<HTMLInputElement>(null);
  const folder = useRef<HTMLInputElement>(null);
  const [message, setMessage] = useState("");
  const [choices, setChoices] = useState<Hunter[]>([]);
  const [over, setOver] = useState(false);

  async function take(list: FileList | null) {
    if (!list?.length) return;
    const all = [...list].filter((file) => file.size < MOST);
    // A folder can have the saves of other regions and games, so the right one is known by its place too
    const named = all.filter((file) => file.name.toUpperCase() === SAVE);
    const saves = named.length ? [...named.filter((f) => f.webkitRelativePath.includes("ULUS10084")), ...named] : all;
    let hunters: Hunter[] = [];
    let wishes: Wish[] | null = null;
    try {
      for (const file of saves) if (!hunters.length) hunters = readHunters(new Uint8Array(await file.arrayBuffer()));
      for (const file of all.filter((f) => f.size < 100)) wishes ??= readWishes(new Uint8Array(await file.arrayBuffer()));
    } catch {
      setMessage(texts.theFileCouldNotBe);
      return;
    }
    if (!hunters.length && !wishes) {
      setMessage(fillIn(texts.noHunterInThereIt, { save: SAVE }));
      return;
    }
    if (wishes) onWishes(wishes);
    if (hunters.length === 1) keepHunter(hunters[0]);
    setChoices(hunters.length > 1 ? hunters : []);
    setMessage(hunters.length ? (wishes ? texts.yourSaveAndYourWishlist : fillIn(texts.yourSaveIsHereFor, { wishlist: WISHLIST })) : texts.yourWishlistIsHere);
  }

  const drop = {
    onDragOver: (event: DragEvent) => { event.preventDefault(); setOver(true); },
    onDragLeave: () => setOver(false),
    onDrop: (event: DragEvent) => { event.preventDefault(); setOver(false); take(event.dataTransfer.files); },
  };
  return (
    <section {...drop} aria-label={texts.loadYourSave} className={`border-2 border-dashed p-3 ${over ? "border-note bg-pick/30" : "border-slate bg-weave/80"}`}>
      {!loaded && (
        <>
          <h2 className="carved text-xl">{texts.loadYourSave}</h2>
          <p className="mb-3 max-w-[65ch] text-dust">
            {richText(texts.inYourPpssppFolderOpen, { strong: (inner) => <strong className="text-bone">{inner}</strong>, save: SAVE, strong2: (inner) => <strong className="text-bone">{inner}</strong>, wishlist: WISHLIST })}
          </p>
        </>
      )}
      <div className="flex flex-wrap items-center gap-2">
        <button type="button" className={`button ${loaded ? "quiet" : ""}`} onClick={() => folder.current!.click()}>{loaded ? texts.loadItAgain : texts.chooseTheFolder}</button>
        <button type="button" className="button quiet" onClick={() => files.current!.click()}>{texts.chooseFiles}</button>
        {loaded && <button type="button" className="link min-h-11 px-2 text-dust" onClick={() => { keepHunter(null); onWishes([]); setMessage(""); }}>{texts.forgetMyHunter}</button>}
      </div>
      {choices.length > 0 && (
        <div className="mt-3 flex flex-wrap items-center gap-2"><span>{texts.whichOneAreYou}</span>
          {choices.map((hunter, i) => <button key={i} type="button" className="choice m-0!" onClick={() => { keepHunter(hunter); setChoices([]); }}>{hunter.name}</button>)}
        </div>
      )}
      <p role="status" className="mt-2 text-note empty:hidden">{message}</p>
      <input ref={folder} type="file" hidden {...{ webkitdirectory: "" }} data-pick="folder" onChange={(e) => { take(e.target.files); }} onClick={(e) => { e.currentTarget.value = ""; }} />
      <input ref={files} type="file" hidden multiple data-pick="files" onChange={(e) => { take(e.target.files); }} onClick={(e) => { e.currentTarget.value = ""; }} />
    </section>
  );
}
