import { serversNow } from "@/lib/data/adhoc";

export const dynamic = "force-dynamic";
export const maxDuration = 15;

/** Who is online now. The host keeps an answer for half a minute, so the ad hoc servers are not asked for every visitor. */
export const GET = async () => Response.json(await serversNow(), { headers: { "Cache-Control": "public, max-age=0, s-maxage=30, stale-while-revalidate=60" } });
