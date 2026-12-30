import Link from "next/link";
import { ChangeList } from "@/components/change-list";
import { GitHub, Icon } from "@/components/icons";
import { JsonLd } from "@/components/json-ld";
import { PageHead } from "@/components/page-head";
import { CHANGELOG } from "@/data/changelog";
import { absolute, asset, AUTHOR, NAME, pageMetadata, PATCH_SIZE, SOURCE, VERSION } from "@/lib/site";

const newest = CHANGELOG[0];
const page = pageMetadata({
  title: `${NAME} changelog: what is new in ${VERSION}`,
  description: `${NAME} ${VERSION}: ${newest.title}. All ${CHANGELOG.length} versions of the free Monster Hunter Freedom mod, with everything new, better and fixed.`,
  path: "/changelog/",
});
export const metadata = { ...page, alternates: { ...page.alternates, types: { "application/rss+xml": absolute("/changelog/feed.xml") } } };

export default function ChangelogPage() {
  return (
    <>
      <PageHead title="Changelog" path="/changelog/"><p>{CHANGELOG.length} versions so far. {VERSION} is the newest.</p></PageHead>
      <div className="grid items-start gap-6 lg:grid-cols-[1fr_18rem]">
        <ChangeList />
        <aside className="panel grid gap-2 p-3 max-lg:-order-1 sm:max-lg:grid-cols-2 lg:sticky lg:top-20">
          <Link href="/patcher/" className="button">Get {VERSION}</Link>
          <a href={`${SOURCE}/releases/latest`} className="button quiet"><GitHub className="size-5" />Release on GitHub</a>
          <p className="text-base text-dust sm:max-lg:col-span-2">To update, patch your original ISO again. Your save goes on, but don&apos;t load a savestate from before.</p>
          <ul className="max-sm:hidden max-lg:flex max-lg:flex-wrap max-lg:gap-x-2 sm:max-lg:col-span-2">
            {[
              [asset("/patch/mhf1x.xdelta"), `Only the patch, ${Math.ceil(PATCH_SIZE / 1024)} KB`],
              [asset("/changelog/feed.xml"), "Feed of new versions"],
              [`${SOURCE}/issues`, "Report a problem"],
              [`${SOURCE}/blob/main/SPEC.md`, "Technical notes"],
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
