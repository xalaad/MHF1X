import Link from "next/link";
import { JsonLd } from "@/components/json-ld";
import { PageHead } from "@/components/page-head";
import { Patcher } from "@/components/patcher";
import { absolute, AUTHOR, GAME, NAME, pageMetadata, SOURCE, VERSION } from "@/lib/site";
import words from "#locale/pages.json" with { type: "json" };
import { fillIn } from "@/lib/text";
import { richText } from "@/lib/rich-text";

const texts = words.patcher;

export const metadata = pageMetadata({
  title: fillIn(texts.namePatcherPatchYourIso, { name: NAME }),
  description: fillIn(texts.putNameVersionIntoYour, { name: NAME, version: VERSION, game: GAME }),
  path: "/patcher/",
});

const QUESTIONS = [
  [texts.isMySaveSafe, texts.yesYourSaveWorksWith],
  [texts.doesItWorkOnMy, texts.itShouldInPpssppFor],
  [texts.doesItWorkOnA, texts.thatHasNotBeenTested],
  [texts.whichVersionsOfTheGame, texts.onlyTheUsaVersionUlus],
  [texts.canIBringMySave, fillIn(texts.withTheSaveConverter, { name: NAME })],
  [texts.whyDoesMyBrowserDownload, texts.itDoesntTheSaveButton],
  [texts.howDoIUpdate, texts.patchYourOriginalIsoAgain],
  [texts.canYouGiveMeThe, texts.noYouNeedYourOwn],
];

export default function PatcherPage() {
  return (
    <>
      <PageHead title={texts.patcher} path="/patcher/">
        <p>{richText(texts.patchYourOwnIsoOnce, { link: (inner) => <Link href="/changelog/" className="link">{inner}</Link>, version: VERSION })}</p>
      </PageHead>
      <Patcher />
      <section className="mt-10">
        <h2 className="carved text-2xl">{texts.questions}</h2>
        <div className="mt-3 gap-x-10 md:columns-2">
          {QUESTIONS.map(([question, answer]) => (
            <details key={question} className="break-inside-avoid border-b border-slate">
              <summary className="min-h-11 py-2 font-bold">{question}</summary>
              <p className="pb-3">{richText(answer, { link: (inner) => <Link href="/save-converter/" className="link">{inner}</Link> })}</p>
            </details>
          ))}
        </div>
      </section>
      <JsonLd data={{
        "@type": "SoftwareApplication", name: NAME, softwareVersion: VERSION, applicationCategory: "GameApplication",
        operatingSystem: "PSP, PPSSPP", author: { "@type": "Person", name: AUTHOR, url: SOURCE }, url: absolute("/patcher/"), offers: { "@type": "Offer", price: 0, priceCurrency: "USD" },
      }} />
      <JsonLd data={{
        "@type": "FAQPage",
        mainEntity: QUESTIONS.map(([name, text]) => ({ "@type": "Question", name, acceptedAnswer: { "@type": "Answer", text: text.replace(/<\/?link>/g, "") } })),
      }} />
    </>
  );
}
