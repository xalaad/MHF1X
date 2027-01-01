"use client";

import { type DragEvent, useEffect, useRef, useState } from "react";
import { readHunters } from "@/lib/save";
import { ABOUT_FILE, convert, type Region, regionOf, REGIONS, relock, SAVE_FILE, zip } from "@/lib/save-region";
import words from "#locale/hunter.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.saveConverter;
const ALL = Object.keys(REGIONS) as Region[];
const PICTURES = ["ICON0.PNG", "PIC1.PNG"];
const MOST = 1 << 20; // bytes: none of the files is that big

interface Found { from: Region; save: Uint8Array; about: Uint8Array; pictures: { name: string; data: Uint8Array }[]; hunters: string[] }

const bytes = async (file: File) => new Uint8Array(await file.arrayBuffer());
/** The folder a file was in, as far as the browser says it. */
const folderOf = (file: File) => file.webkitRelativePath.split("/").slice(0, -1).join("/");

/** All saves of the game among the files: one for each region at most has a folder of its own. */
async function look(files: File[]): Promise<Found[]> {
  const found: Found[] = [];
  for (const folder of new Set(files.map(folderOf))) {
    const here = files.filter((file) => folderOf(file) === folder && file.size < MOST);
    const named = (name: string) => here.find((file) => file.name.toUpperCase() === name);
    const [save, about] = [named(SAVE_FILE), named(ABOUT_FILE)];
    if (!save || !about) continue;
    const [saved, told] = [await bytes(save), await bytes(about)];
    const from = regionOf(told);
    if (!from) continue;
    let hunters: string[] = [];
    try { hunters = readHunters(relock(saved, from, "usa")).map((hunter) => hunter.name); } catch { continue; }
    if (!hunters.length) continue;
    const pictures = await Promise.all(PICTURES.flatMap((name) => { const file = named(name); return file ? [bytes(file).then((data) => ({ name, data }))] : []; }));
    found.push({ from, save: saved, about: told, pictures, hunters });
  }
  return found;
}

/** Everything happens in the browser. The save that was chosen is only read. */
export function SaveConverter() {
  const files = useRef<HTMLInputElement>(null), folder = useRef<HTMLInputElement>(null);
  const [found, setFound] = useState<Found[]>([]);
  const [at, setAt] = useState(0);
  const [to, setTo] = useState<Region | null>(null);
  const [made, setMade] = useState<{ url: string; folder: string } | null>(null);
  const [message, setMessage] = useState("");
  const [over, setOver] = useState(false);
  const save = found[at];

  useEffect(() => () => { if (made) URL.revokeObjectURL(made.url); }, [made]);

  async function take(list: FileList | null) {
    if (!list?.length) return;
    const all = [...list];
    setMade(null); setTo(null); setAt(0); setMessage("");
    try {
      const saves = await look(all);
      setFound(saves);
      if (!saves.length) setMessage(fillIn(texts.noSaveInThere, { save: SAVE_FILE, about: ABOUT_FILE }));
    } catch { setFound([]); setMessage(texts.couldNotBeRead); }
  }

  async function make(region: Region) {
    setTo(region); setMade(null); setMessage("");
    try {
      const done = await convert(save.save, save.about, region), name = REGIONS[region].folder;
      const inside = [{ name: SAVE_FILE, data: done.save }, { name: ABOUT_FILE, data: done.about }, ...save.pictures];
      const file = zip(inside.map((one) => ({ name: `${name}/${one.name}`, data: one.data })));
      setMade({ url: URL.createObjectURL(new Blob([file as BlobPart], { type: "application/zip" })), folder: name });
    } catch { setMessage(texts.couldNotBeRead); }
  }

  const drop = {
    onDragOver: (event: DragEvent) => { event.preventDefault(); setOver(true); },
    onDragLeave: () => setOver(false),
    onDrop: (event: DragEvent) => { event.preventDefault(); setOver(false); take(event.dataTransfer.files); },
  };
  return (
    <section {...drop} aria-label={texts.title} className={`border-2 border-dashed p-3 sm:p-4 ${over ? "border-note bg-pick/30" : "border-slate bg-weave/80"}`}>
      <h2 className="carved text-xl">{texts.yourSave}</h2>
      <p className="mb-3 max-w-[65ch] text-dust">{fillIn(texts.where, { save: SAVE_FILE, about: ABOUT_FILE })}</p>
      <div className="flex flex-wrap items-center gap-2">
        <button type="button" className={`button ${found.length ? "quiet" : ""}`} onClick={() => folder.current!.click()}>{texts.chooseTheFolder}</button>
        <button type="button" className="button quiet" onClick={() => files.current!.click()}>{texts.chooseFiles}</button>
      </div>
      {found.length > 1 && (
        <div className="mt-4 flex flex-wrap" role="group" aria-label={texts.whichSave}>
          {found.map((one, i) => <button key={i} type="button" className="choice" aria-pressed={i === at} onClick={() => { setAt(i); setTo(null); setMade(null); }}>{texts.regions[one.from]}</button>)}
        </div>
      )}
      {save && (
        <>
          <p className="mt-4">{fillIn(texts.found, { hunters: save.hunters.join(", "), region: texts.regions[save.from] })}</p>
          <h2 className="carved mt-4 text-xl">{texts.convertTo}</h2>
          <div className="mt-2 flex flex-wrap" role="group" aria-label={texts.convertTo}>
            {ALL.filter((region) => region !== save.from).map((region) => <button key={region} type="button" className="choice" aria-pressed={region === to} onClick={() => make(region)}>{texts.regions[region]}</button>)}
          </div>
        </>
      )}
      {made && (
        <div className="mt-4">
          <a className="button" href={made.url} download={`${made.folder}.zip`}>{fillIn(texts.saveIt, { file: `${made.folder}.zip` })}</a>
          <p className="mt-2 max-w-[65ch]">{fillIn(texts.putItThere, { folder: made.folder })}</p>
        </div>
      )}
      <p role="status" className="mt-2 text-note empty:hidden">{message}</p>
      <input ref={folder} type="file" hidden {...{ webkitdirectory: "" }} data-pick="folder" onChange={(e) => { take(e.target.files); }} onClick={(e) => { e.currentTarget.value = ""; }} />
      <input ref={files} type="file" hidden multiple data-pick="files" onChange={(e) => { take(e.target.files); }} onClick={(e) => { e.currentTarget.value = ""; }} />
    </section>
  );
}
