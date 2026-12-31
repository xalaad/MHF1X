"use client";

import { useEffect, useState } from "react";
import type { browse, overview, workState } from "@/lib/data/control";
import { asset } from "@/lib/site";
import { useAnswer } from "@/lib/use-answer";
import { Find } from "./find";
import { Icon } from "./icons";
import { Failed, ListShimmer } from "./states";
import words from "#locale/control.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.controlRoom;

type Overview = ReturnType<typeof overview> & { work: ReturnType<typeof workState> };
type Page = NonNullable<ReturnType<typeof browse>>;
const WAIT = 1000;

/** Rebuild the data from the ISO, see its checks, and look into every table. */
export function ControlRoom() {
  const { data, failed, again } = useAnswer<Overview>("/api/control/");
  const [table, setTable] = useState("quests");
  const [text, setText] = useState("");
  const [page, setPage] = useState(0);
  const rows = useAnswer<Page>(`/api/control/?table=${table}&text=${encodeURIComponent(text)}&page=${page}`);
  const running = data?.work?.running;

  useEffect(() => {
    if (!running) return;
    const wait = setTimeout(again, WAIT);
    return () => clearTimeout(wait);
  });

  async function start(what: "data" | "all") {
    await fetch(asset(`/api/control/?what=${what}`), { method: "POST" });
    again();
  }

  if (failed) return <Failed again={again} />;
  if (!data) return <ListShimmer />;
  return (
    <div className="grid gap-4 grid-cols-[minmax(0,1fr)] lg:grid-cols-[20rem_minmax(0,1fr)] lg:items-start">
      <div className="panel">
        <h2 className="bar-title">{texts.database}</h2>
        <div className="p-3">
          <p>{fillIn(texts.madeNN2Mb, { n: new Date(data.made).toLocaleString(), n2: (data.size / 1048576).toFixed(1) })}</p>
          <div className="mt-3 grid gap-2">
            <button type="button" className="button" disabled={running} onClick={() => start("data")}>{texts.rebuildTheData}</button>
            <button type="button" className="button quiet" disabled={running} onClick={() => start("all")}>{texts.rebuildDataAndPictures}</button>
          </div>
          {data.work && (
            <div className="mt-3" role="status">
              <p className={running ? "text-note" : data.work.code ? "text-most" : "text-jade"}>{running ? texts.working : data.work.code ? texts.failedTheOldDataStays : texts.done}</p>
              <pre className="mt-1 max-h-40 overflow-auto bg-black/40 p-2 text-sm whitespace-pre-wrap">{data.work.log}</pre>
            </div>
          )}
        </div>
        <h2 className="bar-title">{texts.checksPassed}</h2>
        <ul className="p-3">{data.checks.map((check) => <li key={check} className="flex gap-2 text-base"><Icon name="check" className="mt-1 size-4 shrink-0 text-jade" />{fillIn(texts.noCheck, { check })}</li>)}</ul>
        <h2 className="bar-title">{texts.tables}</h2>
        <ul>
          {data.tables.map(({ name, rows: count }) => (
            <li key={name}><button type="button" className="row" aria-pressed={name === table} onClick={() => { setTable(name); setPage(0); }}>{name}<span className="numbers ml-auto">{count}</span></button></li>
          ))}
        </ul>
      </div>
      <div className="panel min-w-0">
        <h2 className="bar-title">{table}</h2>
        <Find label={texts.findRows} value={text} onChange={(next) => { setText(next); setPage(0); }} placeholder={texts.anyTextOrNumberIn} className="my-2" />
        {rows.failed ? <Failed again={rows.again} /> : !rows.data ? <ListShimmer /> : (
          <>
            <div className="scroll-row">
              <table className="numbers w-full text-left text-base [&_td]:max-w-72 [&_td]:truncate [&_td]:px-2 [&_td]:py-1 [&_th]:px-2">
                <thead className="bar-title"><tr>{rows.data.columns.map((c) => <th key={c} scope="col">{c}</th>)}</tr></thead>
                <tbody>{rows.data.rows.map((row, i) => <tr key={i} className="border-t border-weave-light">{rows.data!.columns.map((c) => <td key={c}>{row[c]}</td>)}</tr>)}</tbody>
              </table>
            </div>
            <div className="flex items-center justify-between p-2">
              <button type="button" className="button quiet" disabled={!page} onClick={() => setPage(page - 1)}>{texts.back}</button>
              <span className="numbers">{fillIn(texts.totalRowsPageNOf, { total: rows.data.total, n: page + 1, max: Math.max(1, Math.ceil(rows.data.total / rows.data.size)) })}</span>
              <button type="button" className="button quiet" disabled={(page + 1) * rows.data.size >= rows.data.total} onClick={() => setPage(page + 1)}>{texts.next}</button>
            </div>
          </>
        )}
      </div>
    </div>
  );
}
