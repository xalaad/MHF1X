"use client";

import { type DragEvent, useRef, useState } from "react";
import { keepHunter } from "@/lib/hunter";
import { type Hunter, readHunters, readWishes, type Wish } from "@/lib/save";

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
      setMessage("The file could not be read. Close the game and try again.");
      return;
    }
    if (!hunters.length && !wishes) {
      setMessage(`No hunter in there. It needs ${SAVE} from the folder ULUS10084, saved by the USA version.`);
      return;
    }
    if (wishes) onWishes(wishes);
    if (hunters.length === 1) keepHunter(hunters[0]);
    setChoices(hunters.length > 1 ? hunters : []);
    setMessage(hunters.length ? (wishes ? "Your save and your wishlist are here." : `Your save is here. For the mod's wishlist, add ${WISHLIST} too.`) : "Your wishlist is here.");
  }

  const drop = {
    onDragOver: (event: DragEvent) => { event.preventDefault(); setOver(true); },
    onDragLeave: () => setOver(false),
    onDrop: (event: DragEvent) => { event.preventDefault(); setOver(false); take(event.dataTransfer.files); },
  };
  return (
    <section {...drop} aria-label="Load your save" className={`border-2 border-dashed p-3 ${over ? "border-note bg-pick/30" : "border-slate bg-weave/80"}`}>
      {!loaded && (
        <>
          <h2 className="carved text-xl">Load your save</h2>
          <p className="mb-3 max-w-[65ch] text-dust">
            In your PPSSPP folder, open PSP, then SAVEDATA. Choose the whole folder SAVEDATA, or only <strong className="text-bone">{SAVE}</strong> in ULUS10084 and, with the mod, <strong className="text-bone">{WISHLIST}</strong> beside it. The files are read in your browser and never sent anywhere.
          </p>
        </>
      )}
      <div className="flex flex-wrap items-center gap-2">
        <button type="button" className={`button ${loaded ? "quiet" : ""}`} onClick={() => folder.current!.click()}>{loaded ? "Load it again" : "Choose the folder"}</button>
        <button type="button" className="button quiet" onClick={() => files.current!.click()}>Choose files</button>
        {loaded && <button type="button" className="link min-h-11 px-2 text-dust" onClick={() => { keepHunter(null); onWishes([]); setMessage(""); }}>Forget my hunter</button>}
      </div>
      {choices.length > 0 && (
        <div className="mt-3 flex flex-wrap items-center gap-2"><span>Which one are you?</span>
          {choices.map((hunter, i) => <button key={i} type="button" className="choice m-0!" onClick={() => { keepHunter(hunter); setChoices([]); }}>{hunter.name}</button>)}
        </div>
      )}
      <p role="status" className="mt-2 text-note empty:hidden">{message}</p>
      <input ref={folder} type="file" hidden {...{ webkitdirectory: "" }} data-pick="folder" onChange={(e) => { take(e.target.files); }} onClick={(e) => { e.currentTarget.value = ""; }} />
      <input ref={files} type="file" hidden multiple data-pick="files" onChange={(e) => { take(e.target.files); }} onClick={(e) => { e.currentTarget.value = ""; }} />
    </section>
  );
}
