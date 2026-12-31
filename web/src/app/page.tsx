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
import words from "#locale/pages.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.home;

const DESCRIPTION = fillIn(texts.freeModAndGuideFor, { game: GAME });

export const metadata: Metadata = {
  ...pageMetadata({ title: fillIn(texts.nameTheGameMod, { name: NAME, game: GAME }), description: DESCRIPTION, path: "/" }),
  title: { absolute: fillIn(texts.nameGameModQuestsDrops, { name: NAME, game: GAME }) },
};

const PREY = ["rathalos", "kirin", "gravios", "lao-shan-lung", "crimson-fatalis"];

const CHOICES: { href: string; look: string; picture: string; name: string; about: string }[] = [
  { href: "#patch", look: "green", picture: "/game/carving.webp", name: texts.patchMyGame, about: fillIn(texts.versionVersionRightOnThis, { version: VERSION }) },
  { href: "/monsters/", look: "red", picture: monsterPicture("rathalos", "small"), name: texts.huntAMonster, about: texts.whereToHitItWhat },
  { href: "#connect", look: "leaf", picture: "/screens/mhx-icon.png", name: texts.huntTogether, about: texts.mhxConnectForAndroidAnd },
  { href: "/weapons/", look: "gold-gate", picture: weaponPicture(144), name: texts.makeGear, about: texts.everyPathMaterialAndThe },
];

export default function Home() {
  const prey = PREY.map((slug) => monsterBySlug(slug)!).map(({ slug, name, zones }) => ({ slug, name, zones: zones[0] }));
  return (
    <>
      <section className="dawn isolate grid items-center gap-x-8 gap-y-4 py-4 md:min-h-[calc(100svh-3.75rem)] md:grid-cols-[1fr_1.25fr]">
        <div>
          <h1 className="carved gold text-6xl leading-none sm:text-7xl lg:text-8xl">{NAME}</h1>
          <p className="mt-3 max-w-[28ch] text-xl font-bold text-balance sm:text-2xl">{fillIn(texts.gameWithEverythingTheGame, { game: GAME })}</p>
          <ul className="mt-6 hidden gap-2 md:grid"><Choices /></ul>
        </div>
        <HeroHunt prey={prey} />
        <ul className="grid gap-2 md:hidden"><Choices /></ul>
      </section>

      <section className="mt-10">
        <h2 className="carved mb-4 text-3xl">{texts.whatItAddsToYour}</h2>
        <FeatureShow />
        <Link href="/features/" className="button mt-4 w-full sm:w-auto">{texts.seeEveryFeature}</Link>
      </section>

      <section id="connect" className="connect mt-16 grid scroll-mt-24 items-center gap-6 md:grid-cols-[1fr_1.25fr]">
        <div>
          <h2 className="carved text-3xl">{texts.mhxConnect}</h2>
          <p className="mt-2 max-w-[42ch] text-lg">{texts.huntTogetherOnPpssppSee}</p>
          <p className="mt-2 max-w-[42ch] text-dust">{texts.forFreedomFreedom2Freedom}</p>
          <div className="mt-4 flex flex-wrap gap-2">
            {DOWNLOADS.map(({ file, name }) => <a key={file} href={asset(file)} download className="button">{name}</a>)}
          </div>
          <Link href="/mhx/" className="link mt-2 inline-block min-h-11 py-2">{texts.howItWorks}</Link>
        </div>
        <div className="devices">
          <img src={asset("/screens/mhx.png")} alt={texts.mhxOnWindowsTheFour} width={1240} height={800} loading="lazy" />
          <img src={asset("/screens/mhx-phone-play.jpg")} alt={texts.mhxOnAPhoneThe} width={800} height={1720} loading="lazy" />
        </div>
      </section>

      <section id="patch" className="mt-16 scroll-mt-24">
        <div className="mb-4">
          <h2 className="carved text-3xl">{texts.patchYourGame}</h2>
          <p className="mt-2 max-w-[75ch]">{texts.youNeedYourOwnIso}</p>
          <Link href="/patcher/" className="link inline-block min-h-11 py-2">{texts.questionsAboutPatching}</Link>
          <Link href="/changelog/" className="link ml-5 inline-block min-h-11 py-2">{fillIn(texts.whatIsNewInVersion, { version: VERSION })}</Link>
        </div>
        <Patcher />
      </section>
      <JsonLd data={{
        "@type": "WebSite", name: NAME, alternateName: ["MHF1X mod", fillIn(texts.game1Guide, { game: GAME }), "MHF1 guide"], url: absolute("/"), description: DESCRIPTION, inLanguage: "en",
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
