import type { NextRequest } from "next/server";
import { ownServerNow, Refused } from "@/lib/data/own-server";

export const dynamic = "force-dynamic";
export const maxDuration = 15;

/** One server of the visitor's choice. */
export async function GET({ nextUrl: { searchParams } }: NextRequest) {
  try {
    const now = await ownServerNow((searchParams.get("host") ?? "").trim().toLowerCase(), (searchParams.get("report") ?? "").trim().slice(0, 300));
    return Response.json(now, { headers: { "Cache-Control": "public, max-age=0, s-maxage=30, stale-while-revalidate=60" } });
  } catch (e) {
    if (!(e instanceof Refused)) throw e;
    return Response.json({ error: e.message }, { status: 400, headers: { "Cache-Control": "no-store" } });
  }
}
