import type { Metadata } from "next";
import Link from "next/link";
import { DOWNLOADS } from "@/app/mhx/downloads";
import { FeatureShow } from "@/components/feature-show";
import { HeroHunt } from "@/components/hero-hunt";
import { JsonLd } from "@/components/json-ld";
import { Patcher } from "@/components/patcher";
import { monsterBySlug } from "@/lib/data/monsters";
import { monsterPicture, weaponPicture } from "@/lib/paths";
import { absolute, asset, AUTHOR, GAME, NAME, pageMetadata, SOURCE, VERSION } from "@/lib/site";

const DESCRIPTION = `Free mod and guide for ${GAME} 1 (MHF1, PSP): every drop with its chance, monster weaknesses in 3D, all quests, weapon trees and armor skills.`;

export const metadata: Metadata = {
  ...pageMetadata({ title: `${NAME}, the ${GAME} mod`, description: DESCRIPTION, path: "/" }),
  title: { absolute: `${NAME}: ${GAME} mod, quests, drops and weapon trees` },
};

const PREY = ["rathalos", "kirin", "gravios", "lao-shan-lung", "crimson-fatalis"];

const CHOICES: { href: string; look: string; picture: string; name: string; about: string }[] = [
  { href: "#patch", look: "green", picture: "/game/carving.webp", name: "Patch my game", about: `Version ${VERSION}, right on this page` },
  { href: "/monsters/", look: "red", picture: monsterPicture("rathalos", "small"), name: "Hunt a monster", about: "Where to hit it, what it gives, which quest" },
  { href: "#connect", look: "leaf", picture: "/screens/mhx-icon.png", name: "Hunt together", about: "MHX Connect for Android and Windows" },
  { href: "/weapons/", look: "gold-gate", picture: weaponPicture(144), name: "Make gear", about: "Every path, material and the best quests" },
];

export default function Home() {
  const prey = PREY.map((slug) => monsterBySlug(slug)!).map(({ slug, name, zones }) => ({ slug, name, zones: zones[0] }));
  return (
    <>
      <section className="dawn isolate grid items-center gap-x-8 gap-y-4 py-4 md:min-h-[calc(100svh-3.75rem)] md:grid-cols-[1fr_1.25fr]">
        <div>
          <h1 className="carved gold text-6xl leading-none sm:text-7xl lg:text-8xl">{NAME}</h1>
          <p className="mt-3 max-w-[28ch] text-xl font-bold text-balance sm:text-2xl">{GAME}, with everything the game never told you</p>
          <ul className="mt-6 hidden gap-2 md:grid"><Choices /></ul>
        </div>
        <HeroHunt prey={prey} />
        <ul className="grid gap-2 md:hidden"><Choices /></ul>
      </section>

      <section className="mt-10">
        <h2 className="carved mb-4 text-3xl">What it adds to your game</h2>
        <FeatureShow />
        <Link href="/features/" className="button mt-4 w-full sm:w-auto">See every feature</Link>
      </section>

      <section id="connect" className="connect mt-16 grid scroll-mt-24 items-center gap-6 md:grid-cols-[1fr_1.25fr]">
        <div>
          <h2 className="carved text-3xl">MHX Connect</h2>
          <p className="mt-2 max-w-[42ch] text-lg">Hunt together on PPSSPP. See who is online in every hall, choose your game and press Play. Or make your phone or PC the server for the hunters around you.</p>
          <p className="mt-2 max-w-[42ch] text-dust">For Freedom, Freedom 2, Freedom Unite and Portable 3rd.</p>
          <div className="mt-4 flex flex-wrap gap-2">
            {DOWNLOADS.map(({ file, name }) => <a key={file} href={asset(file)} download className="button">{name}</a>)}
          </div>
          <Link href="/mhx/" className="link mt-2 inline-block min-h-11 py-2">How it works</Link>
        </div>
        <div className="devices">
          <img src={asset("/screens/mhx.png")} alt="MHX on Windows: the four games, the server and its halls" width={1240} height={800} loading="lazy" />
          <img src={asset("/screens/mhx-phone-play.jpg")} alt="MHX on a phone: the chosen game with Play" width={800} height={1720} loading="lazy" />
        </div>
      </section>

      <section id="patch" className="mt-16 grid scroll-mt-24 gap-6 md:grid-cols-[1fr_1.4fr] md:items-center">
        <div>
          <h2 className="carved text-3xl">Patch your game</h2>
          <p className="mt-2 max-w-[45ch]">You need your own ISO of the USA version. The patch takes seconds, your save goes on, and your original stays untouched.</p>
          <Link href="/patcher/" className="link mt-2 inline-block min-h-11 py-2">Questions about patching</Link>
          <Link href="/changelog/" className="link mt-2 ml-5 inline-block min-h-11 py-2">What is new in {VERSION}</Link>
        </div>
        <Patcher />
      </section>
      <JsonLd data={{
        "@type": "WebSite", name: NAME, alternateName: ["MHF1X mod", `${GAME} 1 guide`, "MHF1 guide"], url: absolute("/"), description: DESCRIPTION, inLanguage: "en",
        author: { "@type": "Person", name: AUTHOR, url: SOURCE },
        about: { "@type": "VideoGame", name: GAME, alternateName: ["MHF1", `${GAME} 1`], gamePlatform: "PlayStation Portable", publisher: { "@type": "Organization", name: "Capcom" } },
      }} />
    </>
  );
}

function Choices() {
  return CHOICES.map(({ href, look, picture, name, about }) => (
    <li key={href}>
      <Link href={href} className={`gate ${look}`}>
        <img src={asset(picture)} alt="" />
        <span className="leading-tight"><strong className="carved block text-2xl">{name}</strong><span className="mt-1 block">{about}</span></span>
      </Link>
    </li>
  ));
}
