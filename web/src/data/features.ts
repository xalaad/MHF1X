// What the mod changes, for the features page. The README has the same facts: keep them in step.
// The texts are in src/locales/en/features.json, under the same ids. An id is a part of addresses: it stays when a title changes.
import highlights from "./highlights.json" with { type: "json" };
import texts from "#locale/features.json" with { type: "json" };

type Id = keyof typeof texts.features;
type Colour = "note" | "jade" | "most" | "dust" | "ember" | "lit" | null;

/** Whole pictures in public/screens, never a part of one: the game, a window of MHX, or up to three phones side by side. */
export interface Shots {
  shots: string[];
  kind: "game" | "window" | "phone";
}

/** Captured, drawn like the game's menus (at most four lines fit), or pictures of the game's models. */
export type Art = Shots | { colours: Colour[] } | { pictures: string[] } | { scene: "damage" | "fps" | "gather" | "angle" | "buttons" };

interface Words {
  title: string;
  /** One line for the tile. */
  short: string;
  text: string;
  /** How it works and what to know, a short sentence each. */
  details: string[];
  /** Where to switch it in the MHF1X options. */
  option?: string;
  /** The name of the page where to try it. */
  link?: string;
  /** What else to say about the picture. */
  note?: string;
  card?: { title: string; lines: string[][] };
}

export interface Feature extends Words {
  id: Id;
  href?: string;
  art: Art;
}

export interface FeatureGroup {
  id: keyof typeof texts.groups;
  name: string;
  features: Feature[];
}

const game = (name: string): Shots => ({ shots: [`live/${name}.webp`], kind: "game" });
const pc = (name: string): Shots => ({ shots: [`${name}.png`], kind: "window" });
const phone = (...names: string[]): Shots => ({ shots: names.map((name) => `mhx-phone-${name}.jpg`), kind: "phone" });

const LIST: { id: FeatureGroup["id"]; features: Pick<Feature, "id" | "href" | "art">[] }[] = [
  { id: "sos", features: [
    { id: "sos-flares", href: "/sos/", art: game("sos-fired") },
    { id: "quest-board", href: "/gathering-hall/", art: game("quest-board") },
    { id: "join-mid-hunt", art: game("joined") },
    { id: "sos-notices", art: game("sos-notice") },
    { id: "change-world", art: game("change-world") },
  ] },
  { id: "hunt", features: [
    { id: "monster-health", art: game("fight") },
    { id: "damage-numbers", art: game("damage") },
    { id: "ailments", art: game("ailments") },
    { id: "breakable-parts", art: game("parts") },
    { id: "sharpness-bar", art: game("sharpness") },
    { id: "party-health", art: { colours: ["jade", "note", "most"] } },
    { id: "hold-to-gather", art: game("play") },
    { id: "action-ring", href: "/farm/", art: { scene: "gather" } },
    { id: "map-spots", art: { colours: ["jade", "note", "most", "lit"] } },
    { id: "quick-combine", art: { colours: [null, "jade", "jade"] } },
    { id: "longer-carving", art: { pictures: ["/game/monsters/lao-shan-lung-small.webp"] } },
    { id: "quest-time", art: game("time") },
  ] },
  { id: "drops", features: [
    { id: "quest-rewards", href: "/quests/", art: game("rewards") },
    { id: "carves", href: "/monsters/", art: game("carves") },
    { id: "weakness", href: "/monsters/rathalos/", art: game("weakness") },
    { id: "gathering", art: game("gathering") },
  ] },
  { id: "smith", features: [
    { id: "materials-at-the-smith", href: "/weapons/", art: game("materials") },
    { id: "wishlist", href: "/hunter/", art: game("wishlist") },
    { id: "armor-set-search", href: "/armor/", art: { colours: ["jade", null, null, "dust"] } },
    { id: "the-smith-in-a-quest", art: { colours: ["lit", null, null] } },
  ] },
  { id: "town", features: [
    { id: "bigger-boxes", art: game("box") },
    { id: "item-sets", art: game("sets") },
    { id: "farm-menu", href: "/farm/", art: game("farm") },
    { id: "meal-forecast", href: "/kitchen/", art: game("meal") },
    { id: "felyne-skills", href: "/kitchen/", art: game("felyne") },
    { id: "boxes-nearby", art: game("boxes") },
    { id: "meals-in-the-hall", href: "/gathering-hall/", art: game("table") },
    { id: "true-attack", art: game("attack") },
    { id: "ps2-bonuses", art: { colours: [null, null, null] } },
  ] },
  { id: "online", features: [
    { id: "servers-in-the-game", href: "/gathering-hall/", art: game("servers") },
    { id: "list-of-halls", href: "/gathering-hall/", art: game("halls") },
    { id: "see-the-others", art: { pictures: ["/game/armor/male-head-12-small.webp", "/game/armor/male-chest-12-small.webp", "/game/armor/female-chest-6-small.webp"] } },
    { id: "event-quests", href: "/quests/", art: game("events") },
    { id: "treasure-hunts-alone", art: game("treasure") },
  ] },
  { id: "mhx-connect", features: [
    { id: "mhx-on-your-phone", href: "/mhx/", art: phone("play", "patch", "online", "halls") },
    { id: "your-phone-as-the-server", href: "/mhx/", art: phone("server", "play") },
    { id: "sos-in-mhx", href: "/mhx/", art: pc("mhx-sos") },
    { id: "four-games-one-play-button", href: "/mhx/", art: pc("mhx") },
    { id: "all-servers-with-their-halls", href: "/mhx/", art: pc("mhx-online") },
    { id: "your-pc-as-the-server", href: "/mhx/", art: pc("mhx-local") },
    { id: "add-any-server", href: "/mhx/", art: pc("mhx-add") },
    { id: "who-came-and-left", href: "/mhx/", art: pc("mhx-activity") },
  ] },
  { id: "feel", features: [
    { id: "60-fps-test", art: game("fps") },
    { id: "faster-loading", art: { colours: ["jade", "jade", "jade", "jade"] } },
    { id: "input-buffer", art: game("play") },
    { id: "roll-protection", art: { colours: [null, null, "jade"] } },
    { id: "camera-and-map", art: { scene: "angle" } },
    { id: "buttons-that-count", art: { scene: "buttons" } },
    { id: "yian-garuga", href: "/monsters/yian-garuga/", art: { pictures: ["/game/monsters/yian-garuga-small.webp"] } },
    { id: "friendship", art: { colours: ["note", "jade"] } },
    { id: "one-options-screen", art: game("options") },
  ] },
];

export const FEATURES: FeatureGroup[] = LIST.map(({ id, features }) => ({
  id, name: texts.groups[id], features: features.map((feature) => ({ ...feature, ...(texts.features[feature.id] as Words) })),
}));

const BY_ID = new Map<string, Feature>(FEATURES.flatMap((g) => g.features).map((f) => [f.id, f]));

function pick(ids: string[]): Feature[] {
  return ids.map((id) => {
    const feature = BY_ID.get(id);
    if (!feature) throw new Error(`highlights.json: there is no feature "${id}"`);
    return feature;
  });
}

/** What the home page shows first. Only highlights.json changes from release to release: ids from the list above, in their order. */
export const TOP = pick(highlights);
