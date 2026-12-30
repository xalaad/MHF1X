import { anchor, CHANGELOG, KINDS } from "@/data/changelog";
import { absolute, NAME } from "@/lib/site";

export const dynamic = "force-static";

const safe = (text: string) => text.replaceAll("&", "&amp;").replaceAll("<", "&lt;").replaceAll(">", "&gt;");

/** The versions as a feed, for readers that tell people about a new one. */
export function GET() {
  const items = CHANGELOG.filter((entry) => entry.date).map(({ version, date, title, changes }) => {
    const url = absolute(`/changelog/#${anchor(version)}`);
    const lines = changes.map(({ kind, text }) => `${KINDS.find((k) => k.kind === kind)!.name}: ${text}`).join("\n");
    return `<item><title>${safe(`${NAME} ${version}: ${title}`)}</title><link>${url}</link><guid>${url}</guid><pubDate>${new Date(date!).toUTCString()}</pubDate><description>${safe(lines)}</description></item>`;
  });
  return new Response(
    `<?xml version="1.0" encoding="UTF-8"?>\n<rss version="2.0"><channel><title>${NAME} versions</title><link>${absolute("/changelog/")}</link><description>What is new in ${NAME}</description><language>en</language>${items.join("")}</channel></rss>`,
    { headers: { "content-type": "application/rss+xml; charset=utf-8" } },
  );
}
