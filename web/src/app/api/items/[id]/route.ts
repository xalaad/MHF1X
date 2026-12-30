import { answer, refuse } from "@/lib/api";
import { itemById } from "@/lib/data/items";

export async function GET(_: Request, { params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const item = /^\d{1,4}$/.test(id) ? itemById(Number(id)) : null;
  return item ? answer(item) : refuse(404, "no such item");
}
