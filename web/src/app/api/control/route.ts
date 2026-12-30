import { revalidatePath } from "next/cache";
import type { NextRequest } from "next/server";
import { refuse } from "@/lib/api";
import { allowed, browse, justRebuilt, overview, rebuild, workState } from "@/lib/data/control";

const fresh = (data: unknown, status = 200) => Response.json(data, { status, headers: { "Cache-Control": "no-store" } });

export function GET(request: NextRequest) {
  if (!allowed(request.headers.get("host"))) return refuse(404, "not found");
  const { searchParams: ask } = request.nextUrl;
  if (justRebuilt()) revalidatePath("/", "layout");
  const table = ask.get("table");
  if (!table) return fresh({ ...overview(), work: workState() });
  const found = browse(table, ask.get("text") ?? "", Math.max(0, Number(ask.get("page")) || 0));
  return found ? fresh(found) : refuse(404, "no such table");
}

export function POST(request: NextRequest) {
  const host = request.headers.get("host");
  // Another website in the same browser must not be able to start anything here
  if (!allowed(host) || request.headers.get("origin") !== `http://${host}`) return refuse(404, "not found");
  const started = rebuild(request.nextUrl.searchParams.get("what") === "all");
  return fresh({ started }, started ? 202 : 409);
}
