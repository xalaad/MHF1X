import Link from "next/link";
import type { ReactNode } from "react";
import { absolute } from "@/lib/site";
import { Icon } from "./icons";
import { JsonLd } from "./json-ld";
import words from "#locale/site.json" with { type: "json" };

interface Crumb {
  name: string;
  path: string;
}

/** The title of a page, and the way to it for search engines. The menus above show that way already. */
export function PageHead({ title, trail = [], path, children }: { title: string; trail?: Crumb[]; path: string; children?: ReactNode }) {
  const crumbs = [{ name: words.pageHead.home, path: "/" }, ...trail, { name: title, path }];
  const back = trail.at(-1);
  return (
    <header className="mb-3 flex flex-wrap items-baseline gap-x-4 pt-3">
      {back && <Link href={back.path} className="link inline-flex min-h-11 w-full items-center gap-1 text-dust lg:hidden"><Icon name="back" className="size-4" />{back.name}</Link>}
      <h1 className="carved text-2xl leading-tight sm:text-3xl">{title}</h1>
      {children && <div className="max-w-[75ch] text-dust">{children}</div>}
      <JsonLd data={{
        "@type": "BreadcrumbList",
        itemListElement: crumbs.map((crumb, i) => ({ "@type": "ListItem", position: i + 1, name: crumb.name, item: absolute(crumb.path) })),
      }} />
    </header>
  );
}
