import type { Metadata } from "next";
import Link from "next/link";
import { AskTheMod } from "@/components/ask-the-mod";
import { HeroHunt } from "@/components/hero-hunt";
import { Icon, type IconName } from "@/components/icons";
import { JsonLd } from "@/components/json-ld";
import { Patcher } from "@/components/patcher";
import { monsterBySlug } from "@/lib/data/monsters";
import { absolute, AUTHOR, GAME, NAME, pageMetadata, SOURCE, VERSION } from "@/lib/site";

const DESCRIPTION = `Free mod and guide for ${GAME} 1 (MHF1, PSP): every drop with its chance, monster weaknesses in 3D, all quests, weapon trees and armor skills.`;

export const metadata: Metadata = {
  ...pageMetadata({ title: `${NAME}, the ${GAME} mod`, description: DESCRIPTION, path: "/" }),
  title: { absolute: `${NAME}: ${GAME} mod, quests, drops and weapon trees` },
};

const PREY = ["rathalos", "kirin", "gravios", "lao-shan-lung", "crimson-fatalis"];

const CHOICES: { href: string; icon: IconName; name: string; about: string }[] = [
  { href: "#patch", icon: "mod", name: "Patch my game", about: `Version ${VERSION}, right on this page` },
  { href: "/monsters/", icon: "hunt", name: "Hunt a monster", about: "Where to hit it, what it gives, which quest" },
  { href: "/weapons/", icon: "gear", name: "Make gear", about: "Every path, material and the best quests" },
];

export default function Home() {
  const prey = PREY.map((slug) => monsterBySlug(slug)!).map(({ slug, name, zones }) => ({ slug, name, zones: zones[0] }));
  return (
    <>
      <section className="isolate grid items-center gap-x-8 gap-y-4 py-4 md:min-h-[calc(100svh-3.75rem)] md:grid-cols-[1fr_1.25fr]">
        <div>
          <h1 className="carved text-6xl leading-none sm:text-7xl lg:text-8xl">{NAME}</h1>
          <p className="mt-3 max-w-[28ch] text-xl font-bold text-balance sm:text-2xl">{GAME}, with everything the game never told you</p>
          <ul className="mt-6 hidden gap-2 md:grid"><Choices /></ul>
        </div>
        <HeroHunt prey={prey} />
        <ul className="grid gap-2 md:hidden"><Choices /></ul>
      </section>

      <section className="mt-10">
        <h2 className="carved mb-4 text-3xl">Ask the mod</h2>
        <AskTheMod />
        <Link href="/features/" className="button mt-4 w-full sm:w-auto">See every feature</Link>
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
  return CHOICES.map(({ href, icon, name, about }) => (
    <li key={href}>
      <Link href={href} className="group flex min-h-18 items-center gap-4 border-l-4 border-jade bg-weave/90 px-4 py-2 hover:bg-pick">
        <Icon name={icon} className="size-8 shrink-0 text-note" />
        <span className="leading-tight"><strong className="block text-xl">{name}</strong><span className="text-dust group-hover:text-white">{about}</span></span>
      </Link>
    </li>
  ));
}
