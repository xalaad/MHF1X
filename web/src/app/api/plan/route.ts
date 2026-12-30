import type { NextRequest } from "next/server";
import { answer, refuse } from "@/lib/api";
import { planFor } from "@/lib/data/plan";

const MOST = 60;

/** ?items=325x10,405x2 : an item's number and how many of it. */
export function GET(request: NextRequest) {
  const wanted = (request.nextUrl.searchParams.get("items") ?? "").split(",").map((part) => /^(\d{1,4})x(\d{1,4})$/.exec(part));
  if (wanted.length > MOST || wanted.some((match) => !match)) return refuse(400, "items: 325x10,405x2");
  return answer(planFor(wanted.map((match) => ({ id: Number(match![1]), count: Number(match![2]) }))));
}
