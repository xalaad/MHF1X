import Link from "next/link";
import { PageHead } from "@/components/page-head";
import { Section } from "@/components/section";
import { asset, pageMetadata, SOURCE } from "@/lib/site";
import { DOWNLOADS } from "./downloads";

export const metadata = pageMetadata({
  title: "MHX Connect: Monster Hunter on PPSSPP, online on Android and Windows",
  description: "Free app for Monster Hunter Freedom, Freedom 2, Freedom Unite and Portable 3rd in PPSSPP: see who is online in every hall, make your phone or PC the server for your Wi-Fi or hotspot, and press Play.",
  path: "/mhx/",
});

const PHONE = [
  { title: "Swipe to your game", text: "Your name, your server and Play. MHX sets them in PPSSPP and starts the game.", file: "mhx-phone-play.jpg" },
  { title: "Everybody online", text: "All servers with their ping and hunters, the ones around you first.", file: "mhx-phone-online.jpg" },
  { title: "Every hall by name", text: "Who is in which hall, before you connect.", file: "mhx-phone-halls.jpg" },
  { title: "Your phone as the server", text: "On Wi-Fi or its own hotspot, without a PC and without the internet.", file: "mhx-phone-server.jpg" },
];

const WINDOWS = [
  { title: "Every server at a glance", text: "All public servers with their ping, how full they were at the last looks, and their halls with the hunters by name. Click a heading to sort.", file: "mhx-online.png" },
  { title: "Your PC as the server", text: "One switch, on Wi-Fi, Ethernet, hotspot or VPN, each with its address to copy. It needs no internet, and finds other servers around you.", file: "mhx-local.png" },
  { title: "Servers of your own", text: "Add any server in three steps. MHX checks it and looks for its live data by itself.", file: "mhx-add.png" },
  { title: "Who came and left", text: "The hunters who arrive and leave, by hall and server, with a message if you like.", file: "mhx-activity.png" },
];

export default function MhxPage() {
  return (
    <>
      <PageHead title="MHX Connect" path="/mhx/">
        <p>Every Monster Hunter of the PSP, online together on PPSSPP: Freedom, Freedom 2, Freedom Unite and Portable 3rd. The phone needs no PC, and the PC needs no phone.</p>
        <ul className="mt-4 grid gap-3 sm:grid-cols-2 lg:max-w-3xl">
          {DOWNLOADS.map(({ file, name, about }) => (
            <li key={file}><a href={asset(file)} download className="button w-full">{name}</a><p className="mt-1 text-center text-base text-dust">{about}</p></li>
          ))}
        </ul>
      </PageHead>
      <Section title="On your phone">
        <ul className="grid grid-cols-2 gap-4 lg:grid-cols-4">
          {PHONE.map(({ title, text, file }) => (
            <li key={title}>
              <img src={asset(`/screens/${file}`)} alt="" width={800} height={1720} className="h-auto w-full rounded-xl border-3 border-[#c79043]" />
              <h3 className="mt-2 text-xl font-bold">{title}</h3><p>{text}</p>
            </li>
          ))}
        </ul>
        <ol className="mt-6 max-w-[70ch] list-decimal space-y-2 pl-6 marker:text-note">
          <li>Open the downloaded MHX.apk. Android asks once if your browser may install apps: allow it.</li>
          <li>Open PPSSPP&apos;s folder and the one with your games. PPSSPP has to keep its files in a folder you chose, not in its private one.</li>
          <li>Enter your hunter&apos;s name, choose a server and press Play. If name or server are new, MHX asks you to close PPSSPP first.</li>
        </ol>
      </Section>
      <Section title="On Windows">
        <img src={asset("/screens/mhx.png")} alt="MHX: the four games, your hunter, the chosen server with its halls, and the Play button" width={1240} height={800} loading="lazy" className="h-auto w-full border-2 border-jade" />
        <ul className="mt-5 grid gap-5 sm:grid-cols-2">
          {WINDOWS.map(({ title, text, file }) => (
            <li key={title}>
              <img src={asset(`/screens/${file}`)} alt="" width={1240} height={800} loading="lazy" className="h-auto w-full border-2 border-jade" />
              <h3 className="mt-2 text-xl font-bold">{title}</h3><p>{text}</p>
            </li>
          ))}
        </ul>
      </Section>
      <Section title="In one Wi-Fi, or on a hotspot">
        <ol className="max-w-[70ch] list-decimal space-y-2 pl-6 marker:text-note">
          <li>One of you switches the server on: Nearby on a phone, Local network on a PC. If Windows asks, allow it on private networks.</li>
          <li>The others choose it in MHX, where it shows up by itself, and press Play.</li>
          <li>Without MHX: PPSSPP, Settings, Networking. Add the address that MHX shows, and leave “Relay server mode” unticked.</li>
          <li>Go online and enter the same hall. PPSSPP says “P2P mode” on each: only then can you hunt together.</li>
        </ol>
      </Section>
      <Section title="Before you start it">
        <ul className="max-w-[70ch] list-disc space-y-2 pl-6 marker:text-note">
          <li>Neither app comes from a store, so Windows and Google Play Protect may warn the first time. The source code is open, for <a href={`${SOURCE}/tree/main/android`} className="link">Android</a> and <a href={`${SOURCE}/tree/main/mhx`} className="link">Windows</a>.</li>
          <li>It changes only the nickname and the networking settings of PPSSPP, and keeps a copy from before the first change.</li>
          <li>Its server takes only devices of your own network, and opens nothing in your router. In a public Wi-Fi, leave it off.</li>
        </ul>
        <p className="mt-3 max-w-[70ch] text-dust">Only curious who is online? The <Link href="/gathering-hall/" className="link">Gathering Hall</Link> shows it here. The hunters in these pictures are made up.</p>
      </Section>
    </>
  );
}
