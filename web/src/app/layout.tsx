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
import { asset, AUTHOR, GAME, NAME, SITE_URL, SOURCE, VERSION } from "@/lib/site";
import "./globals.css";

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
  title: { default: `${NAME}, the ${GAME} mod`, template: `%s | ${GAME}` },
  authors: [{ name: AUTHOR, url: SOURCE }],
  creator: AUTHOR,
  verification: { google: process.env.GOOGLE_SITE_VERIFICATION },
  applicationName: NAME,
  icons: { icon: asset("/game/icon.png"), apple: asset("/game/icon.png") },
};

const FOOTER = [["", "GitHub"], ["/releases", "Releases"], ["#readme", "Guide to the mod"], ["/issues", "Report a problem"], ["/blob/main/LICENSE", "MIT License"]];

export const viewport: Viewport = { themeColor: "#2b1a10", colorScheme: "dark", viewportFit: "cover" };

export default function Layout({ children }: { children: ReactNode }) {
  const cloth = { "--cloth": `url("${asset("/game/cloth.webp")}")` } as CSSProperties;
  const ways = menu();
  return (
    <html lang="en" className={`${metamorphous.variable} ${alegreya.variable}`} style={cloth} data-scroll-behavior="smooth">
      <body className="flex flex-col pb-[calc(3.75rem+env(safe-area-inset-bottom))] lg:pb-0">
        <a href="#content" className="button fixed top-2 left-2 z-30 not-focus:sr-only">Skip to the content</a>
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
              <a href={SOURCE} className="tool max-sm:hidden" aria-label={`${NAME} on GitHub`} title="GitHub"><GitHub className="size-5" /></a>
            </div>
          </div>
        </header>
        <main id="content" className="mx-auto w-full max-w-7xl flex-1 px-2 pb-8 sm:px-6">{children}</main>
        <footer className="leather border-t-2 border-jade py-3 text-base text-dust">
          <nav aria-label={`About ${NAME}`} className="mx-auto flex max-w-7xl flex-wrap gap-x-5 px-2 sm:px-6">
            <Link href="/changelog/" className="link inline-flex min-h-11 items-center">Version {VERSION}: what is new</Link>
            {FOOTER.map(([path, name]) => <a key={name} href={SOURCE + path} className="link inline-flex min-h-11 items-center">{name}</a>)}
          </nav>
          <p className="mx-auto max-w-7xl px-2 sm:px-6">
            {NAME} is a free mod made by fans, not affiliated with or endorsed by Capcom. {GAME}, its artwork, music and data
            belong to Capcom. You need your own copy of the game. Made by <a href={SOURCE} rel="author" className="link">{AUTHOR}</a>.
          </p>
        </footer>
        <BottomNavigation signs={ways.pages} />
        <Search />
        <ItemSheet />
        <HintLayer />
      </body>
    </html>
  );
}
