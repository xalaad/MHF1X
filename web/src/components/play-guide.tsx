"use client";

import Link from "next/link";
import { type KeyboardEvent, type ReactNode, useEffect, useRef, useState } from "react";
import { DOWNLOADS } from "@/app/mhx/downloads";
import { asset, VERSION } from "@/lib/site";
import words from "#locale/online.json" with { type: "json" };
import { fillIn } from "@/lib/text";
import { richText } from "@/lib/rich-text";

const texts = words.playGuide;

const FILE = fillIn(texts.mhf1xVVersionIso, { version: VERSION });

/** What to do with the patched game: alone, online, or with friends in one room. */
export function PlayGuide() {
  const [way, setWay] = useState(0);
  const [phone, setPhone] = useState(false);
  const tabs = useRef<HTMLDivElement>(null);
  useEffect(() => setPhone(/Android/i.test(navigator.userAgent)), []);

  const downloads = (
    <span className="mt-2 flex flex-wrap gap-2">
      {(phone ? DOWNLOADS : [...DOWNLOADS].reverse()).map(({ file, name }, i) => <a key={file} href={asset(file)} download className={`button ${i ? "quiet" : ""}`}>{name}</a>)}
    </span>
  );
  const ways: { name: string; about: string; picture: string; tall?: boolean; steps: [title: string, text: ReactNode][]; more?: ReactNode }[] = [
    {
      name: texts.playAlone, about: texts.straightIntoTheVillage, picture: "live/menu.webp",
      steps: [
        [texts.openItInPpsspp, <>{richText(texts.putFileBesideYourOther, { strong: (inner) => <strong>{inner}</strong>, file: FILE })}</>],
        [texts.loadYourSaveInThe, texts.yourOldSaveGoesOn],
        [texts.pressStartThenMhf1xOptions, texts.almostEverythingIsOnAlready],
      ],
      more: <Link href="/features/" className="link inline-block py-2">{texts.seeWhatIsNewIn}</Link>,
    },
    {
      name: texts.goOnline, about: texts.huntWithAnybody, picture: "live/servers.webp",
      steps: [
        [texts.getMhxConnect, <>{fillIn(texts.itShowsWhoIsOnline, { downloads })}</>],
        [texts.chooseGameNameAndServer, <>{richText(texts.showMhxTheFolderWith, { strong: (inner) => <strong>{inner}</strong>, file: FILE })}</>],
        [texts.enterTheGatheringHallWith, texts.inTheVillageCircleAt],
      ],
      more: (
        <details>
          <summary className="min-h-11 py-2 font-bold">{texts.withoutMhxConnect}</summary>
          <p className="pb-2">{richText(texts.inPpssppOpenSettingsNetworking, { strong: (inner) => <strong>{inner}</strong>, link: (inner) => <Link href="/gathering-hall/" className="link">{inner}</Link> })}</p>
        </details>
      ),
    },
    {
      name: texts.inOneRoom, about: texts.noInternetNeeded, picture: "mhx-phone-server.jpg", tall: true,
      steps: [
        [texts.oneDeviceIsTheServer, <>{fillIn(texts.installMhxConnectAndTurn, { downloads })}</>],
        [texts.theOthersJoinItsWi, texts.mhxOnTheirDeviceFinds],
        [texts.meetInTheSameHall, texts.enterTheGatheringHallWith2],
      ],
      more: <Link href="/mhx/" className="link inline-block py-2">{texts.moreAboutMhxConnect}</Link>,
    },
  ];
  const { picture, tall, steps, more } = ways[way];

  function arrows(e: KeyboardEvent) {
    const by = e.key === "ArrowRight" ? 1 : e.key === "ArrowLeft" ? -1 : 0;
    if (!by) return;
    e.preventDefault();
    const to = (way + by + ways.length) % ways.length;
    setWay(to);
    (tabs.current!.children[to] as HTMLElement).focus();
  }

  return (
    <div>
      <div ref={tabs} role="tablist" aria-label={texts.howDoYouWantTo} className="ways" onKeyDown={arrows}>
        {ways.map(({ name, about }, i) => (
          <button key={name} type="button" role="tab" id={`way-${i}`} aria-selected={i === way} aria-controls="way" tabIndex={i === way ? 0 : -1} onClick={() => setWay(i)}>
            <strong>{name}</strong><span>{about}</span>
          </button>
        ))}
      </div>
      <div key={way} id="way" role="tabpanel" aria-labelledby={`way-${way}`} className="way">
        <div>
          <ol>{steps.map(([title, text]) => <li key={title}><h4>{title}</h4><div>{text}</div></li>)}</ol>
          <div className="mt-3">{more}</div>
        </div>
        <img src={asset(`/screens/${picture}`)} alt="" loading="lazy" className={tall ? "tall" : ""} />
      </div>
    </div>
  );
}
