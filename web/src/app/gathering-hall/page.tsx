import Link from "next/link";
import { HallList } from "@/components/hall-list";
import { PageHead } from "@/components/page-head";
import { Section } from "@/components/section";
import { asset, GAME, pageMetadata } from "@/lib/site";

export const metadata = pageMetadata({
  title: "Gathering Hall online, with the MHF1X mod",
  description: `Playing ${GAME} online with the MHF1X mod: a list of all ten halls with their hunters, others visible in the hall, and what works with unmodded games.`,
  path: "/gathering-hall/",
});

const TOGETHER: [what: string, both: string, one: string][] = [
  ["Hunting together", "Yes", "Yes"],
  ["Seeing the hunters in your hall before a quest", "Yes", "You see them. They see only those of their own quest, as in the original."],
  ["Health of the others in a quest", "Yes", "You see theirs"],
  ["Damage numbers", "Each sees their own", "You see your own"],
  ["New equipment from the hall's item box", "At once", "They keep seeing your old look"],
];

const HALL = [
  { image: "hall-table.png", title: "Order at the table", text: "At the hall's tables, circle asks whether to sit or to order a meal.", href: "/kitchen/", link: "To the kitchen" },
  { image: "treasure-card.png", title: "Treasure hunts alone", text: "Treshi offers all five without a connection too, once your story has reached them.", href: "/quests/", link: "To the quests" },
  { image: "quest-card.png", title: "19 event quests", text: "Japan could download them. They are on the hall's quest list now, with new English texts.", href: "/quests/", link: "To the quests" },
];

export default function HallPage() {
  return (
    <>
      <PageHead title="Gathering Hall" path="/gathering-hall/">
        <p>Going online used to be a guess. The mod lists all ten halls with everybody in them before you choose one.</p>
      </PageHead>
      <HallList />
      <Section title="Who sees what">
        <div className="panel scroll-row">
          <table className="w-full min-w-[36rem] text-left [&_td]:px-3 [&_td]:py-2 [&_th]:px-3 [&_th]:py-2">
            <thead className="bar-title"><tr><th scope="col">Online</th><th scope="col">Both have the mod</th><th scope="col">Only you have it</th></tr></thead>
            <tbody>{TOGETHER.map(([what, both, one]) => <tr key={what} className="border-t border-weave-light"><th scope="row">{what}</th><td>{both}</td><td>{one}</td></tr>)}</tbody>
          </table>
        </div>
      </Section>
      <Section title="More in the hall">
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
        <p className="mt-4 max-w-[70ch] text-dust">The box of your house beside the shop is an item box, and a farm box stands between the tables and the quest board.</p>
      </Section>
      <Section title="How to play online">
        <ol className="max-w-[70ch] list-decimal space-y-2 pl-6 marker:text-note">
          <li>In PPSSPP, open Settings, Networking. Turn on networking, and enter the same ad hoc server address on every device.</li>
          <li>Give every device another nickname there: that name is what the list of halls shows.</li>
          <li>In the game, go to the Gathering Hall and choose to play online. Set “Online Gathering Hall” in the MHF1X options to Manual to see the list, or Auto to let the game pick one.</li>
        </ol>
      </Section>
    </>
  );
}
