import { notFound } from "next/navigation";
import type { ReactNode } from "react";
import { ClassMenu, WeaponHall } from "@/components/weapon-hall";
import { weaponLines } from "@/lib/data/gear";
import { CLASSES, term } from "@/lib/labels";

interface Props {
  params: Promise<{ class: string }>;
  children: ReactNode;
}

export const generateStaticParams = () => CLASSES.map(({ slug }) => ({ class: slug }));

export default async function ClassLayout({ params, children }: Props) {
  const slug = (await params).class;
  const kind = CLASSES.find((c) => c.slug === slug);
  if (!kind) notFound();
  const weapons = weaponLines(kind.name);
  return (
    <>
      <ClassMenu chosen={slug} />
      <WeaponHall weapons={weapons} name={term(kind.name)}>{children}</WeaponHall>
    </>
  );
}
