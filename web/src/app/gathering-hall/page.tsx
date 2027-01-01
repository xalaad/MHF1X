import Link from "next/link";
import { LiveHalls } from "@/components/live-halls";
import { PageHead } from "@/components/page-head";
import { Section } from "@/components/section";
import { onlineQuests } from "@/lib/data/quests";
import { rankOf } from "@/lib/labels";
import { asset, GAME, pageMetadata } from "@/lib/site";
import words from "#locale/pages.json" with { type: "json" };
import { fillIn } from "@/lib/text";
import { richText } from "@/lib/rich-text";

const texts = words.gatheringHall;

export const metadata = pageMetadata({
  title: texts.gatheringHallWhoIsOnline,
  description: fillIn(texts.liveTheHuntersInEvery, { game: GAME }),
  path: "/gathering-hall/",
});

const TOGETHER: [what: string, both: string, one: string][] = [
  [texts.huntingTogether, texts.yes, texts.yes],
  [texts.seeingTheHuntersInYour, texts.yes, texts.youSeeThemTheySee],
  [texts.healthOfTheOthersIn, texts.yes, texts.youSeeTheirs],
  [texts.damageNumbers, texts.eachSeesTheirOwn, texts.youSeeYourOwn],
  [texts.newEquipmentFromTheHalls, texts.atOnce, texts.theyKeepSeeingYourOld],
];

const HALL = [
  { image: "live/table.webp", title: texts.orderAtTheTable, text: texts.atTheHallsTablesCircle, href: "/kitchen/", link: texts.toTheKitchen },
  { image: "live/treasure.webp", title: texts.treasureHuntsAlone, text: texts.treshiOffersAllFiveWithout, href: "/quests/", link: texts.toTheQuests },
  { image: "live/events.webp", title: texts.n19EventQuests, text: texts.japanCouldDownloadThemThey, href: "/quests/", link: texts.toTheQuests },
];

export default function HallPage() {
  return (
    <>
      <PageHead title={texts.gatheringHall} path="/gathering-hall/">
        <p>{texts.whoIsOnlineRightNow}</p>
      </PageHead>
      <LiveHalls quests={Object.fromEntries(onlineQuests().map((quest) => [quest.id, { name: quest.name, slug: quest.slug, rank: rankOf(quest), stars: quest.stars }]))} />
      <p className="mt-2 max-w-[75ch] text-base text-dust">{texts.aVisitorNamedMhf1xLooks}</p>
      <Section title={texts.whoSeesWhat}>
        <div className="panel scroll-row">
          <table className="w-full min-w-[36rem] text-left [&_td]:px-3 [&_td]:py-2 [&_th]:px-3 [&_th]:py-2">
            <thead className="bar-title"><tr><th scope="col">{texts.online}</th><th scope="col">{texts.bothHaveTheMod}</th><th scope="col">{texts.onlyYouHaveIt}</th></tr></thead>
            <tbody>{TOGETHER.map(([what, both, one]) => <tr key={what} className="border-t border-weave-light"><th scope="row">{what}</th><td>{both}</td><td>{one}</td></tr>)}</tbody>
          </table>
        </div>
      </Section>
      <Section title={texts.moreInTheHall}>
        <ul className="grid gap-5 sm:grid-cols-3">
          {HALL.map(({ image, title, text, href, link }) => (
            <li key={title}>
              <img src={asset(`/screens/${image}`)} alt="" width={800} height={454} loading="lazy" className="w-full border-2 border-jade" />
              <h3 className="mt-2 text-xl font-bold">{title}</h3>
              <p>{text}</p>
              <Link href={href} className="link inline-block min-h-11 py-2">{link}</Link>
            </li>
          ))}
        </ul>
        <p className="mt-4 max-w-[70ch] text-dust">{texts.theBoxOfYourHouse}</p>
      </Section>
      <Section title={texts.howToPlayOnline}>
        <ol className="max-w-[70ch] list-decimal space-y-2 pl-6 marker:text-note">
          <li>{richText(texts.mhxConnectDoesTheNext, { link: (inner) => <Link href="/mhx/" className="link">{inner}</Link> })}</li>
          <li>{texts.inPpssppOpenSettingsNetworking}</li>
          <li>{texts.giveEveryDeviceAnotherNickname}</li>
          <li>{texts.inTheGameGoTo}</li>
          <li>{texts.chooseTheSameWorldAnd}</li>
        </ol>
      </Section>
    </>
  );
}
