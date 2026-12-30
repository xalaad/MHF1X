import type { NextRequest } from "next/server";
import { answer } from "@/lib/api";
import { search } from "@/lib/data/search";

const LONGEST = 60;

export const GET = (request: NextRequest) => {
  const asked = request.nextUrl.searchParams;
  return answer(search((asked.get("q") ?? "").slice(0, LONGEST), asked.get("kind")));
};
