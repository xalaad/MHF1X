import type { Metadata, Viewport } from "next";
import localFont from "next/font/local";
import Link from "next/link";
import type { CSSProperties, ReactNode } from "react";
import { ItemSheet } from "@/components/item-sheet";
import { GitHub } from "@/components/icons";
import { Music } from "@/components/music";
import { HintLayer } from "@/components/hint";
import { BottomNavigation, HunterButton, Navigation } from "@/components/navigation";
import { Search, SearchButton } from "@/components/search";
import { menu } from "@/lib/data/menu";
import { asset, AUTHOR, GAME, NAME, SITE_URL, SOURCE, VERSION, WHETSTONE } from "@/lib/site";
import "./globals.css";
import words from "#locale/site.json" with { type: "json" };
import { fillIn, LOCALE } from "@/lib/text";
import { richText } from "@/lib/rich-text";

const texts = words.layout;

const metamorphous = localFont({ src: "../fonts/metamorphous.woff2", variable: "--font-metamorphous" });
const alegreya = localFont({
  src: [
    { path: "../fonts/alegreya-sans-400.woff2", weight: "400" },
    { path: "../fonts/alegreya-sans-700.woff2", weight: "700" },
  ],
  variable: "--font-alegreya",
});

export const metadata: Metadata = {
  metadataBase: new URL(SITE_URL),
  title: { default: fillIn(texts.nameTheGameMod, { name: NAME, game: GAME }), template: `%s | ${GAME}` },
  authors: [{ name: AUTHOR, url: SOURCE }],
  creator: AUTHOR,
  verification: { google: process.env.GOOGLE_SITE_VERIFICATION },
  applicationName: NAME,
  icons: { icon: asset("/game/icon.png"), apple: asset("/game/icon.png") },
};

const FOOTER = [["", texts.github], ["/releases", texts.releases], ["/blob/main/docs/GUIDE.md", texts.guideToTheMod], ["/issues", texts.reportAProblem], ["/blob/main/LICENSE", "MIT License"]];

export const viewport: Viewport = { themeColor: "#2b1a10", colorScheme: "dark", viewportFit: "cover" };

export default function Layout({ children }: { children: ReactNode }) {
  const cloth = { "--cloth": `url("${asset("/game/cloth.webp")}")` } as CSSProperties;
  const ways = menu();
  return (
    <html lang={LOCALE.code} dir={LOCALE.dir} className={`${metamorphous.variable} ${alegreya.variable}`} style={cloth} data-scroll-behavior="smooth">
      <body className="flex flex-col pb-[calc(3.75rem+env(safe-area-inset-bottom))] lg:pb-0">
        <a href="#content" className="button fixed top-2 left-2 z-30 not-focus:sr-only">{texts.skipToTheContent}</a>
        <header className="sticky top-0 z-20 leather border-b-2 border-jade">
          <div className="mx-auto flex max-w-7xl items-center justify-between gap-3 px-2 sm:px-6">
            <Link href="/" className="banner min-h-14 shrink-0 max-sm:-ml-2 lg:min-h-18">
              <img src={asset("/game/icon.png")} alt="" width={48} height={48} className="size-9 lg:size-12" />
              <span className="carved gold text-xl lg:text-2xl">{NAME}</span>
            </Link>
            <Navigation menu={ways} />
            <div className="flex items-center">
              <HunterButton />
              <SearchButton />
              <Music />
              <a href={SOURCE} className="tool max-sm:hidden" aria-label={fillIn(texts.nameOnGithub, { name: NAME })} title={texts.github}><GitHub className="size-5" /></a>
            </div>
          </div>
        </header>
        <main id="content" className="mx-auto w-full max-w-7xl flex-1 px-2 pb-8 sm:px-6">{children}</main>
        <footer className="leather border-t-2 border-jade py-3 text-base text-dust">
          <nav aria-label={fillIn(texts.aboutName, { name: NAME })} className="mx-auto flex max-w-7xl flex-wrap gap-x-5 px-2 sm:px-6">
            <Link href="/changelog/" className="link inline-flex min-h-11 items-center">{fillIn(texts.versionVersionWhatIsNew, { version: VERSION })}</Link>
            {FOOTER.map(([path, name]) => <a key={name} href={SOURCE + path} className="link inline-flex min-h-11 items-center">{name}</a>)}
          </nav>
          <p className="mx-auto max-w-7xl px-2 sm:px-6">
            {richText(texts.nameIsAFreeMod, { name: NAME, game: GAME, link: (inner) => <a href={SOURCE} rel="author" className="link">{inner}</a>, author: AUTHOR })}
          </p>
          <p className="mx-auto max-w-7xl px-2 sm:px-6">
            {richText(texts.inspiredByWhetstone, { whetstone: (inner) => <a href={WHETSTONE} className="link">{inner}</a> })}
          </p>
        </footer>
        <BottomNavigation menu={ways} />
        <Search />
        <ItemSheet />
        <HintLayer />
      </body>
    </html>
  );
}
