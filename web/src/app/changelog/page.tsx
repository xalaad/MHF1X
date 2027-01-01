import Link from "next/link";
import { ChangeList } from "@/components/change-list";
import { GitHub, Icon } from "@/components/icons";
import { JsonLd } from "@/components/json-ld";
import { PageHead } from "@/components/page-head";
import { CHANGELOG } from "@/data/changelog";
import { absolute, asset, AUTHOR, NAME, pageMetadata, PATCH_SIZE, SOURCE, VERSION } from "@/lib/site";
import words from "#locale/pages.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.changelog;

const newest = CHANGELOG[0];
const page = pageMetadata({
  title: fillIn(texts.nameChangelogWhatIsNew, { name: NAME, version: VERSION }),
  description: fillIn(texts.nameVersionTitleAllN, { name: NAME, version: VERSION, title: newest.title, n: CHANGELOG.length }),
  path: "/changelog/",
});
export const metadata = { ...page, alternates: { ...page.alternates, types: { "application/rss+xml": absolute("/changelog/feed.xml") } } };

export default function ChangelogPage() {
  return (
    <>
      <PageHead title={texts.changelog} path="/changelog/"><p>{fillIn(texts.nVersionsSoFarVersion, { n: CHANGELOG.length, version: VERSION })}</p></PageHead>
      <div className="grid items-start gap-6 lg:grid-cols-[1fr_18rem]">
        <ChangeList />
        <aside className="panel grid gap-2 p-3 max-lg:-order-1 sm:max-lg:grid-cols-2 lg:sticky lg:top-20">
          <Link href="/patcher/" className="button">{fillIn(texts.getVersion, { version: VERSION })}</Link>
          <a href={`${SOURCE}/releases/latest`} className="button quiet"><GitHub className="size-5" />{texts.releaseOnGithub}</a>
          <Link href="/roadmap/" className="button quiet sm:max-lg:col-span-2"><Icon name="next" className="size-5" />{texts.whatComesNext}</Link>
          <p className="text-base text-dust sm:max-lg:col-span-2">{texts.toUpdatePatchYourOriginal}</p>
          <ul className="max-sm:hidden max-lg:flex max-lg:flex-wrap max-lg:gap-x-2 sm:max-lg:col-span-2">
            {[
              [asset("/patch/mhf1x.xdelta"), fillIn(texts.onlyThePatchCeilKb, { ceil: Math.ceil(PATCH_SIZE / 1024) })],
              [asset("/changelog/feed.xml"), texts.feedOfNewVersions],
              [`${SOURCE}/issues`, texts.reportAProblem],
              [`${SOURCE}/blob/main/docs/SPEC.md`, texts.technicalNotes],
            ].map(([href, name]) => <li key={href}><a href={href} className="row px-1! max-lg:w-auto"><Icon name="next" className="size-4 text-note" />{name}</a></li>)}
          </ul>
        </aside>
      </div>
      <JsonLd data={{
        "@type": "SoftwareApplication", name: NAME, softwareVersion: VERSION, applicationCategory: "GameApplication", operatingSystem: "PSP, PPSSPP",
        releaseNotes: newest.changes.map(({ text }) => text).join(" "), dateModified: newest.date, url: absolute("/changelog/"),
        author: { "@type": "Person", name: AUTHOR, url: SOURCE }, offers: { "@type": "Offer", price: 0, priceCurrency: "USD" },
      }} />
    </>
  );
}
