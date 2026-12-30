// What all answers of the site's read-only API have in common.
const KEEP = "public, max-age=300, stale-while-revalidate=86400";

export const answer = (data: unknown) => Response.json(data, { headers: { "Cache-Control": KEEP } });

export const refuse = (status: number, error: string) => Response.json({ error }, { status });
