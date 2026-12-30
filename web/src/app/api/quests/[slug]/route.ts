import { answer, refuse } from "@/lib/api";
import { questBySlug } from "@/lib/data/quests";

export async function GET(_: Request, { params }: { params: Promise<{ slug: string }> }) {
  const quest = questBySlug((await params).slug);
  return quest ? answer(quest) : refuse(404, "no such quest");
}
