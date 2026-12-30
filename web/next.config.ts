import type { NextConfig } from "next";

// Where the site will live, e.g. SITE_URL=https://example.com/mhf1x. The path in it becomes the base path. Vercel says it by itself.
const vercel = process.env.VERCEL_PROJECT_PRODUCTION_URL;
const site = new URL(process.env.SITE_URL ?? (vercel ? `https://${vercel}` : "http://localhost:3000"));
const basePath = site.pathname.replace(/\/$/, "");

const config: NextConfig = {
  agentRules: false,
  // prefetchInlining: with it, a quick click from one weapon class to another asked for a file that was never made (Next.js 16.5.3)
  experimental: { agentUpgrade: false, prefetchInlining: false },
  trailingSlash: true,
  basePath,
  poweredByHeader: false,
  images: { unoptimized: true },
  outputFileTracingIncludes: { "/**": ["./data/mhf1.db"] },
  // BUILD is in the address of every question to the API, so no browser answers a new version from what it kept of an old one
  env: { BUILD: Date.now().toString(36), NEXT_PUBLIC_SITE_URL: site.origin + basePath, NEXT_PUBLIC_BASE_PATH: basePath },
  headers: async () => [
    { source: "/game/:path*", headers: [{ key: "Cache-Control", value: "public, max-age=604800, stale-while-revalidate=2592000" }] },
  ],
};

export default config;
