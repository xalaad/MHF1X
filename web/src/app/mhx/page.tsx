import Link from "next/link";
import { PageHead } from "@/components/page-head";
import { Section } from "@/components/section";
import { asset, pageMetadata, SOURCE } from "@/lib/site";
import { DOWNLOADS } from "./downloads";
import words from "#locale/pages.json" with { type: "json" };
import { richText } from "@/lib/rich-text";

const texts = words.mhx;

export const metadata = pageMetadata({
  title: texts.mhxConnectMonsterHunterOn,
  description: texts.freeAppForMonsterHunter,
  path: "/mhx/",
});

const PHONE = [
  { title: texts.swipeToYourGame, text: texts.yourNameYourServerAnd, file: "mhx-phone-play.jpg" },
  { title: texts.patchAndPatchAgain, text: texts.theModFromYourOriginal, file: "mhx-phone-patch.jpg" },
  { title: texts.sosFlares, text: texts.whoNeedsHelpNow, file: "mhx-phone-sos.jpg" },
  { title: texts.everybodyOnline, text: texts.allServersWithTheirPing, file: "mhx-phone-online.jpg" },
  { title: texts.everyHallByName, text: texts.whoIsInWhichHall, file: "mhx-phone-halls.jpg" },
  { title: texts.yourPhoneAsTheServer, text: texts.onWiFiOrIts, file: "mhx-phone-server.jpg" },
];

const WINDOWS = [
  { title: texts.yourGamesInOneWindow, text: texts.yourHunterYourServer, file: "mhx.png" },
  { title: texts.sosFlares, text: texts.flaresAndHuntsLive, file: "mhx-sos.png" },
  { title: texts.everyServerAtAGlance, text: texts.allPublicServersWithTheir, file: "mhx-online.png" },
  { title: texts.yourPcAsTheServer, text: texts.oneSwitchOnWiFi, file: "mhx-local.png" },
  { title: texts.serversOfYourOwn, text: texts.addAnyServerInThree, file: "mhx-add.png" },
  { title: texts.whoCameAndLeft, text: texts.theHuntersWhoArriveAnd, file: "mhx-activity.png" },
];

export default function MhxPage() {
  return (
    <>
      <PageHead title={texts.mhxConnect} path="/mhx/">
        <p>{texts.everyMonsterHunterOfThe}</p>
        <ul className="mt-4 grid gap-3 sm:grid-cols-2 lg:max-w-3xl">
          {DOWNLOADS.map(({ file, name, about }) => (
            <li key={file}><a href={asset(file)} download className="button w-full">{name}</a><p className="mt-1 text-center text-base text-dust">{about}</p></li>
          ))}
        </ul>
      </PageHead>
      <Section title={texts.onYourPhone}>
        <ul className="grid grid-cols-2 gap-4 sm:grid-cols-3 lg:grid-cols-6">
          {PHONE.map(({ title, text, file }) => (
            <li key={title}>
              <img src={asset(`/screens/${file}`)} alt="" width={800} height={1720} className="h-auto w-full rounded-xl border-3 border-[#c79043]" />
              <h3 className="mt-2 text-xl font-bold">{title}</h3><p>{text}</p>
            </li>
          ))}
        </ul>
        <ol className="mt-6 max-w-[70ch] list-decimal space-y-2 pl-6 marker:text-note">
          <li>{texts.openTheDownloadedMhxApk}</li>
          <li>{texts.openPpssppsFolderAndThe}</li>
          <li>{texts.enterYourHuntersNameChoose}</li>
        </ol>
      </Section>
      <Section title={texts.onWindows}>
        <ul className="grid gap-5 sm:grid-cols-2">
          {WINDOWS.map(({ title, text, file }) => (
            <li key={title}>
              <img src={asset(`/screens/${file}`)} alt="" width={1240} height={800} loading="lazy" className="h-auto w-full border-2 border-jade" />
              <h3 className="mt-2 text-xl font-bold">{title}</h3><p>{text}</p>
            </li>
          ))}
        </ul>
      </Section>
      <Section title={texts.inOneWiFiOr}>
        <ol className="max-w-[70ch] list-decimal space-y-2 pl-6 marker:text-note">
          <li>{texts.oneOfYouSwitchesThe}</li>
          <li>{texts.theOthersChooseItIn}</li>
          <li>{texts.withoutMhxPpssppSettingsNetworking}</li>
          <li>{texts.goOnlineAndEnterThe}</li>
        </ol>
      </Section>
      <Section title={texts.beforeYouStartIt}>
        <ul className="max-w-[70ch] list-disc space-y-2 pl-6 marker:text-note">
          <li>{richText(texts.neitherAppComesFromA, { link: (inner) => <a href={`${SOURCE}/tree/main/mhx/android`} className="link">{inner}</a>, link2: (inner) => <a href={`${SOURCE}/tree/main/mhx/windows`} className="link">{inner}</a> })}</li>
          <li>{texts.itChangesOnlyTheNickname}</li>
          <li>{texts.itsServerTakesOnlyDevices}</li>
        </ul>
        <p className="mt-3 max-w-[70ch] text-dust">{richText(texts.onlyCuriousWhoIsOnline, { link: (inner) => <Link href="/gathering-hall/" className="link">{inner}</Link> })}</p>
      </Section>
    </>
  );
}
