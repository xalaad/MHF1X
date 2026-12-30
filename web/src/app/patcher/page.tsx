import Link from "next/link";
import { JsonLd } from "@/components/json-ld";
import { PageHead } from "@/components/page-head";
import { Patcher } from "@/components/patcher";
import { absolute, AUTHOR, GAME, NAME, pageMetadata, SOURCE, VERSION } from "@/lib/site";

export const metadata = pageMetadata({
  title: `${NAME} patcher: patch your ISO in the browser`,
  description: `Put ${NAME} ${VERSION} into your own ${GAME} ISO (USA, ULUS-10084), right in your browser. Nothing is uploaded, and the result plays in PPSSPP on PC and Android.`,
  path: "/patcher/",
});

const STEPS = [
  "Make an ISO of your own disc: Monster Hunter Freedom, USA, ULUS-10084. It has to be complete and unmodified.",
  "Choose it above. The page checks it at once, and builds the new ISO on your device in seconds.",
  "Open the new ISO in PPSSPP and load your save in the game. Don't load an old savestate: it holds the old game's code and turns the mod off.",
];

const QUESTIONS = [
  ["Is my save safe?", "Yes, your save works with the mod and opens in the original game again. There, the box shows its first 300 places only. Keep a copy anyway."],
  ["Does it work on my phone?", "It should in PPSSPP for Android, but only PPSSPP on Windows has been tested. Patching needs about 750 MB of free space."],
  ["Does it work on a real PSP?", "That has not been tested. It needs custom firmware, because the patched game is not signed."],
  ["Which versions of the game work?", "Only the USA version, ULUS-10084. The European (ULES-00318) and Japanese (ULJM-05066) versions don't."],
  ["Why does my browser download a file at the end?", "It doesn't: the Save button only writes the finished game from your browser to your disk. Chrome and Edge on a computer can write it there directly."],
  ["How do I update?", "Patch your original ISO again. An ISO that already has the mod is refused."],
  ["Can you give me the ISO?", "No. You need your own copy of the game."],
];

export default function PatcherPage() {
  return (
    <>
      <PageHead title="Patcher" path="/patcher/">
        <p>Patch your own ISO once, right here. It never leaves your device. <Link href="/changelog/" className="link">What is new in {VERSION}</Link></p>
      </PageHead>
      <Patcher />
      <div className="mt-10 grid gap-10 md:grid-cols-2">
        <section>
          <h2 className="carved text-2xl">How it works</h2>
          <ol className="mt-3 list-decimal space-y-3 pl-6 marker:font-bold marker:text-note">
            {STEPS.map((step) => <li key={step}>{step}</li>)}
          </ol>
        </section>
        <section>
          <h2 className="carved text-2xl">Questions</h2>
          <div className="mt-3">
            {QUESTIONS.map(([question, answer]) => (
              <details key={question} className="border-b border-slate">
                <summary className="min-h-11 py-2 font-bold">{question}</summary>
                <p className="pb-3">{answer}</p>
              </details>
            ))}
          </div>
        </section>
      </div>
      <JsonLd data={{
        "@type": "SoftwareApplication", name: NAME, softwareVersion: VERSION, applicationCategory: "GameApplication",
        operatingSystem: "PSP, PPSSPP", author: { "@type": "Person", name: AUTHOR, url: SOURCE }, url: absolute("/patcher/"), offers: { "@type": "Offer", price: 0, priceCurrency: "USD" },
      }} />
      <JsonLd data={{
        "@type": "FAQPage",
        mainEntity: QUESTIONS.map(([name, text]) => ({ "@type": "Question", name, acceptedAnswer: { "@type": "Answer", text } })),
      }} />
    </>
  );
}
