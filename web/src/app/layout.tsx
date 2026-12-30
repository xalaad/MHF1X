import type { Metadata, Viewport } from "next";
import localFont from "next/font/local";
import Link from "next/link";
import type { CSSProperties, ReactNode } from "react";
import { ItemSheet } from "@/components/item-sheet";
import { Music } from "@/components/music";
import { HintLayer } from "@/components/hint";
import { BottomNavigation, HunterButton, Navigation } from "@/components/navigation";
import { Search, SearchButton } from "@/components/search";
import { asset, AUTHOR, GAME, NAME, SITE_URL, SOURCE } from "@/lib/site";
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

export const viewport: Viewport = { themeColor: "#0f211c", colorScheme: "dark", viewportFit: "cover" };

export default function Layout({ children }: { children: ReactNode }) {
  const cloth = { "--cloth": `url("${asset("/game/cloth.webp")}")` } as CSSProperties;
  return (
    <html lang="en" className={`${metamorphous.variable} ${alegreya.variable}`} style={cloth} data-scroll-behavior="smooth">
      <body className="flex flex-col pb-[calc(3.75rem+env(safe-area-inset-bottom))] lg:pb-0">
        <a href="#content" className="button fixed top-2 left-2 z-30 not-focus:sr-only">Skip to the content</a>
        <header className="sticky top-0 z-20 border-b-2 border-jade bg-weave">
          <div className="mx-auto flex max-w-7xl items-center justify-between gap-3 px-2 sm:px-6">
            <Link href="/" className="flex min-h-14 items-center gap-2">
              <img src={asset("/game/icon.png")} alt="" width={36} height={36} />
              <span className="carved text-xl">{NAME}</span>
            </Link>
            <Navigation />
            <div className="flex items-center">
              <HunterButton />
              <SearchButton />
              <Music />
            </div>
          </div>
        </header>
        <main id="content" className="mx-auto w-full max-w-7xl flex-1 px-2 pb-8 sm:px-6">{children}</main>
        <footer className="border-t border-slate bg-hide py-3 text-base text-dust">
          <p className="mx-auto max-w-7xl px-2 sm:px-6">
            {NAME} is a free mod made by fans, not affiliated with or endorsed by Capcom. {GAME}, its artwork, music and data
            belong to Capcom. You need your own copy of the game. Made by <a href={SOURCE} rel="author" className="link">{AUTHOR}</a>.
          </p>
        </footer>
        <BottomNavigation />
        <Search />
        <ItemSheet />
        <HintLayer />
      </body>
    </html>
  );
}
