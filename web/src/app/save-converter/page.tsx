import { PageHead } from "@/components/page-head";
import { SaveConverter } from "@/components/save-converter";
import { richText } from "@/lib/rich-text";
import { GAME, pageMetadata, SAVE_TOOLS } from "@/lib/site";
import { fillIn } from "@/lib/text";
import words from "#locale/hunter.json" with { type: "json" };

const texts = words.saveConverter;

export const metadata = pageMetadata({ title: fillIn(texts.metaTitle, { game: GAME }), description: fillIn(texts.metaDescription, { game: GAME }), path: "/save-converter/" });

export default function SaveConverterPage() {
  return (
    <>
      <PageHead title={texts.title} path="/save-converter/"><p>{texts.about}</p></PageHead>
      <SaveConverter />
      <ul className="mt-6 max-w-[75ch] list-disc space-y-1 pl-5">
        {texts.notes.map((note) => <li key={note}>{note}</li>)}
      </ul>
      <p className="mt-4 text-dust">{richText(texts.thanks, { link: (inner) => <a href={SAVE_TOOLS} className="link">{inner}</a> })}</p>
    </>
  );
}
