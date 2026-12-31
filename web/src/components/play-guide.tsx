"use client";

import Link from "next/link";
import { type KeyboardEvent, type ReactNode, useEffect, useRef, useState } from "react";
import { DOWNLOADS } from "@/app/mhx/downloads";
import { asset, VERSION } from "@/lib/site";

const FILE = `MHF1X_v${VERSION}.iso`;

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
      name: "Play alone", about: "Straight into the village", picture: "live/menu.webp",
      steps: [
        ["Open it in PPSSPP", <>Put <strong>{FILE}</strong> beside your other PSP games and start it from there.</>],
        ["Load your save in the game", "Your old save goes on. Don't load an old savestate: it holds the old game's code and turns the mod off."],
        ["Press START, then MHF1X Options", "Almost everything is on already. Here you switch it, in towns and in quests."],
      ],
      more: <Link href="/features/" className="link inline-block py-2">See what is new in your game</Link>,
    },
    {
      name: "Go online", about: "Hunt with anybody", picture: "live/servers.webp",
      steps: [
        ["Get MHX Connect", <>It shows who is online and sets up PPSSPP for you.{downloads}</>],
        ["Choose game, name and server, press Play", <>Show MHX the folder with <strong>{FILE}</strong>. The server with the most hunters is a good start.</>],
        ["Enter the Gathering Hall with circle", "In the village, circle at its door means online. Choose the server that is set, then a hall. Your friends need the same three: server, world and hall."],
      ],
      more: (
        <details>
          <summary className="min-h-11 py-2 font-bold">Without MHX Connect</summary>
          <p className="pb-2">In PPSSPP, open Settings, Networking. Turn on networking, enter the address of a server, for example <strong>socom.cc</strong>, and give yourself a nickname. Everybody enters the same address. <Link href="/gathering-hall/" className="link">All servers, live</Link></p>
        </details>
      ),
    },
    {
      name: "In one room", about: "No internet needed", picture: "mhx-phone-server.jpg", tall: true,
      steps: [
        ["One device is the server", <>Install MHX Connect and turn on its server: under Nearby on a phone, under Local network on a PC.{downloads}</>],
        ["The others join its Wi-Fi or hotspot", "MHX on their device finds the server by itself. They choose it and press Play."],
        ["Meet in the same hall", "Enter the Gathering Hall with circle and choose the same world and hall. For a hall of your own, take the world Private and the same five letters."],
      ],
      more: <Link href="/mhx/" className="link inline-block py-2">More about MHX Connect</Link>,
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
      <div ref={tabs} role="tablist" aria-label="How do you want to play?" className="ways" onKeyDown={arrows}>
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
