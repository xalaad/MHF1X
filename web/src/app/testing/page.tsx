import { PageHead } from "@/components/page-head";
import { TestList } from "@/components/test-list";
import { COUNT } from "@/data/testing";
import { NAME, pageMetadata } from "@/lib/site";
import words from "#locale/testing.json" with { type: "json" };
import { fillIn } from "@/lib/text";

const texts = words.page;

export const metadata = pageMetadata({ title: fillIn(texts.metaTitle, { name: NAME }), description: fillIn(texts.metaDescription, { name: NAME, ...COUNT }), path: "/testing/" });

export default function TestingPage() {
  return (
    <>
      <PageHead title={texts.title} path="/testing/"><p>{fillIn(texts.about, { name: NAME })}</p></PageHead>
      <TestList />
    </>
  );
}
