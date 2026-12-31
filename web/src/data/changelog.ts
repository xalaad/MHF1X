// What changed in every version, newest first. The changelog page, its feed, CHANGELOG.md and the release notes on
// GitHub are all made from this file: after a change run `npm run changelog`. SPEC.md has the technical side.

export type Kind = "new" | "better" | "fixed";

export interface Change {
  kind: Kind;
  text: string;
  /** Where to see it on this site. In features, the part behind # is the feature's title. */
  link?: { href: string; name: string };
}

export interface Version {
  version: string;
  /** Missing for the first versions: nobody wrote it down. */
  date?: string;
  title: string;
  /** Its page on GitHub, under the project's address. Versions before 1.20.0 were never published there. */
  source?: string;
  changes: Change[];
}

const feature = (name: string) => ({ href: `/features/#${name.toLowerCase().replaceAll(/[^a-z0-9]+/g, "-").replaceAll(/^-|-$/g, "")}`, name });
const PATCHER = { href: "/patcher/", name: "Patcher" };

export const CHANGELOG: Version[] = [
  { version: "1.21.6", date: "2026-12-31", title: "Armor sets with the needed pieces only", source: "/releases/tag/v1.21.6", changes: [
    { kind: "better", text: "The search for armor sets shows every way to get your skills, and only the pieces that are needed for them. The other places say Any, so you can wear what you like there.", link: feature("Armor set search") },
    { kind: "new", text: "Each needed piece can be changed for any other one that fits. What you have, or can get first, comes first." },
    { kind: "better", text: "This site's search by skill works the same way, with a limit for rarity, and leaves the free places empty.", link: { href: "/armor/", name: "Armor" } },
    { kind: "fixed", text: "The search offered armor up to rarity 8. The rarest armor in this game is rarity 7." },
    { kind: "fixed", text: "Long lines in Materials were cut off, like the name of Yian Kut-Ku. They now move to their end and back.", link: feature("Materials at the smith") },
    { kind: "fixed", text: "The Wishlist button in the START menu of quests no longer covers the help text." },
    { kind: "fixed", text: "The online screen showed a much too long time for the first server, because it counted the opening of the screen too." },
  ] },
  { version: "1.21.5", date: "2026-12-31", title: "One screen to play online, and MHX Connect", source: "/releases/tag/v1.21.5", changes: [
    { kind: "new", text: "Going online opens one screen: first the servers that answer, with their connection and hunters, then the halls of the one you choose, with everybody's name.", link: { href: "/gathering-hall/", name: "Gathering Hall" } },
    { kind: "new", text: "Five worlds of ten halls: Public for everybody, Low Rank, High Rank and Events for players with MHF1X, and Private for friends with your five-letter code." },
    { kind: "new", text: "To play on another server, a card shows the address to enter in PPSSPP and joins by itself when you come back." },
    { kind: "new", text: "A search for a server in your own Wi-Fi, and help that checks your connection, with steps for playing online, in one Wi-Fi or without internet." },
    { kind: "new", text: "MHX Connect, a free app for Android and Windows, plays every Monster Hunter of the PSP together: it shows who is in which hall, sets your name and server in PPSSPP and starts the game. The phone needs no PC.", link: { href: "/mhx/", name: "Get MHX Connect" } },
    { kind: "new", text: "Your phone or PC can be the server for the hunters around you, in a Wi-Fi, on a hotspot or by cable, without the internet. Others with MHX find it by themselves.", link: feature("Your phone as the server") },
    { kind: "new", text: "This site shows who is online now, in every hall of the public servers. You can add a server of your own.", link: { href: "/gathering-hall/", name: "Gathering Hall" } },
    { kind: "new", text: "Every item on this site says what it does in numbers: healing, bomb and knife damage, traps, whetstones and charms, with the game's own icon.", link: { href: "/items/", name: "Items" } },
    { kind: "fixed", text: "Items that no shop sells no longer show a price, and supply items no longer show a sale.", link: { href: "/items/", name: "Items" } },
    { kind: "better", text: "On this site's armor page the materials of a piece open in the list itself and close again, and items open in a narrow panel beside the page.", link: { href: "/armor/", name: "Armor" } },
    { kind: "new", text: "This site's kitchen explains all 28 Felyne skills: what each does, how rare it is in its own colour, and the best chance a cat can give.", link: { href: "/kitchen/", name: "Felyne skills" } },
    { kind: "better", text: "The home page shows all features by kind, with new, whole pictures from the game and the app that open bigger, and the next one by itself.", link: { href: "/", name: "Home" } },
    { kind: "better", text: "The patcher leads through three clear steps, and the last one says how to play: alone, online, or in one room without the internet.", link: { href: "/patcher/", name: "Patcher" } },
    { kind: "new", text: "Rarity on the armor page: its colour is the light behind every set and piece, with a filter, sorting, resistances and from when on the materials can be had.", link: { href: "/armor/", name: "Armor" } },
    { kind: "better", text: "The smith's three screens have a chapter of their own under Features: materials, wishlist and the search for sets by skill.", link: feature("The smith in a quest") },
  ] },
  { version: "1.20.2", date: "2026-12-30", title: "Every button press counts", source: "/releases/tag/v1.20.2", changes: [
    { kind: "fixed", text: "Triangle on the smith's list opened the materials without showing them, and that invisible screen took every button until you pressed circle. It shows at once now.", link: feature("Materials at the smith") },
    { kind: "fixed", text: "From the second page of the smith's list on, triangle could be refused without a reason.", link: feature("Materials at the smith") },
    { kind: "fixed", text: "Very short taps and quick double presses are no longer lost between two frames, in menus and in hunts.", link: feature("Buttons that count") },
    { kind: "new", text: "Triangle shows the materials in the shop for ready-made weapons and armor too.", link: feature("Materials at the smith") },
    { kind: "better", text: "The Materials hint is in the card of the piece, beside the amount, and only where triangle works." },
  ] },
  { version: "1.20.1", date: "2026-12-30", title: "Only sets you can really make", changes: [
    { kind: "fixed", text: "The armor set search no longer suggests the 11 pieces that no smith makes, like Expert Piercing, unless you already have them.", link: { href: "/armor/", name: "Try the search" } },
    { kind: "new", text: "This site mixes pieces of all sets for up to three skills, by where their materials come from, and shows which piece brings which points.", link: { href: "/armor/", name: "Mix by skill" } },
  ] },
  { version: "1.20.0", date: "2026-12-29", title: "60 FPS", source: "/commit/2cc8159", changes: [
    { kind: "new", text: "60 FPS: one more picture between every two of the game's, while speed, hits and timers stay as they are. A test, and off until you turn it on.", link: feature("60 FPS (test)") },
    { kind: "new", text: "This website: monsters in 3D, quests, weapons, armor, items and the kitchen, with a wishlist that adds up materials and finds the best quests for them. It reads your save, also the wishlist you made in the game.", link: { href: "/hunter/", name: "Your hunter" } },
    { kind: "better", text: "A View tab in the options, for 60 FPS, the camera and the size of the map.", link: feature("Camera and map") },
  ] },
  { version: "1.19.0", date: "2026-12-29", title: "Materials, wishlist and armor sets", changes: [
    { kind: "new", text: "Materials: press triangle at the smith to see what a piece needs, what you have, and where to get the rest.", link: feature("Materials at the smith") },
    { kind: "new", text: "A wishlist for up to 10 pieces that adds up everything that is missing.", link: feature("Wishlist") },
    { kind: "new", text: "A search for armor sets with up to three skills.", link: feature("Armor set search") },
    { kind: "new", text: "All three are in the START menu of quests too, with square." },
  ] },
  { version: "1.18.0", date: "2026-12-29", title: "Less waiting, a wider view", changes: [
    { kind: "new", text: "Hold to Gather and Fast Supplies: one button, held.", link: feature("Hold to gather") },
    { kind: "new", text: "75 seconds instead of 60 to carve Lao-Shan Lung and Fatalis when you hunt alone.", link: feature("Longer carving") },
    { kind: "new", text: "View Angle, Camera Height and Map Size.", link: feature("Camera and map") },
    { kind: "new", text: "True Attack: the number the game calculates with, behind the one it shows.", link: feature("True attack") },
    { kind: "new", text: "PS2 Bonuses, without the PS2.", link: feature("PS2 bonuses") },
    { kind: "new", text: "A second farm box, in the Gathering Hall.", link: feature("Farm menu") },
  ] },
  { version: "1.17.1", date: "2026-12-29", title: "Farm crash", changes: [
    { kind: "fixed", text: "The farm's menu crashed the game after the drop list had been opened.", link: feature("Farm menu") },
  ] },
  { version: "1.17.0", date: "2026-12-29", title: "The whole farm in one menu", changes: [
    { kind: "new", text: "The farm's box opens a menu: harvest all, plant and fertilize three fields, and switch each machine.", link: { href: "/farm/", name: "Try the farm menu" } },
  ] },
  { version: "1.16.0", date: "2026-12-29", title: "One-press harvest", changes: [
    { kind: "new", text: "An item box at the entrance of Kokoto Farm collects everything at once.", link: { href: "/farm/", name: "Farm" } },
  ] },
  { version: "1.15.2", date: "2026-12-29", title: "Gifts of the Village Chief", changes: [
    { kind: "better", text: "The drop list shows the Village Chief's gift for the three quests that have one.", link: feature("Quest rewards") },
  ] },
  { version: "1.15.1", date: "2026-12-29", title: "Certain rewards", changes: [
    { kind: "better", text: "The drop list names the first reward that a quest always gives, and what each points row of a treasure hunt pays.", link: feature("Quest rewards") },
  ] },
  { version: "1.15.0", date: "2026-12-29", title: "Up to 500 places in each box", changes: [
    { kind: "new", text: "Item box and equipment box have three pages, and one more with each of the two books.", link: feature("Bigger boxes") },
    { kind: "new", text: "Treasure hunts offline.", link: feature("Treasure hunts alone") },
    { kind: "better", text: "Long drop lists have pages." },
  ] },
  { version: "1.14.1", date: "2026-12-29", title: "More room", changes: [
    { kind: "better", text: "More room around the text of Item Sets and under the Weakness table." },
  ] },
  { version: "1.14.0", date: "2026-12-29", title: "Better drawings of weaknesses", changes: [
    { kind: "better", text: "The Weakness tab draws every monster in shaded shapes, with part names in the colour of the drawing.", link: feature("Weakness") },
    { kind: "new", text: "Square shows how poison, paralysis and sleep work on it.", link: { href: "/monsters/", name: "Monsters" } },
  ] },
  { version: "1.13.0", date: "2026-12-29", title: "Gathering and weaknesses", changes: [
    { kind: "new", text: "Gathering tab: what each area of the map gives.", link: feature("Gathering") },
    { kind: "new", text: "Weakness tab: how much each part takes, on a drawing of the monster.", link: feature("Weakness") },
  ] },
  { version: "1.12.1", date: "2026-12-29", title: "Hint at the counter", changes: [
    { kind: "better", text: "The Drops hint is at the bottom of the quest's paper, no longer on the money." },
  ] },
  { version: "1.12.0", date: "2026-12-29", title: "Drop list", changes: [
    { kind: "new", text: "Every reward and carve with its chance, at the quest counter and during quests.", link: feature("Quest rewards") },
    { kind: "better", text: "The Time Ring of 1.10.0 is gone again." },
  ] },
  { version: "1.11.1", date: "2026-12-29", title: "Tidier item box", changes: [
    { kind: "fixed", text: "The strip under the item box menu covered Item Sets." },
  ] },
  { version: "1.11.0", date: "2026-12-29", title: "Item sets and quest time", changes: [
    { kind: "new", text: "Five sets for your pouch.", link: feature("Item sets") },
    { kind: "new", text: "The time a quest took, at its end.", link: feature("Quest time") },
    { kind: "better", text: "Sharpness is a line in the blade.", link: feature("Sharpness bar") },
  ] },
  { version: "1.10.0", date: "2026-12-29", title: "Hunt tab", changes: [
    { kind: "new", text: "The health of your party in online quests.", link: feature("Party health") },
    { kind: "new", text: "Sharpness Bar and Time Ring.", link: feature("Sharpness bar") },
  ] },
  { version: "1.9.1", date: "2026-12-29", title: "Room to grow", changes: [
    { kind: "better", text: "Nothing new to see: the mod's memory is one block now, with room for what came after." },
  ] },
  { version: "1.9.0", date: "2026-12-29", title: "See who is in the hall", changes: [
    { kind: "new", text: "Other hunters are drawn in an online hall before a quest starts.", link: feature("See the others") },
    { kind: "better", text: "The list of halls names the players, and calls the halls Gathering Hall A to J.", link: { href: "/gathering-hall/", name: "Gathering Hall" } },
  ] },
  { version: "1.8.1", title: "Easier list of halls", changes: [
    { kind: "better", text: "Empty halls are grey, and the cursor starts on the first hall with hunters.", link: { href: "/gathering-hall/", name: "Try the list" } },
    { kind: "fixed", text: "New equipment also reaches players who are not in your quest yet." },
  ] },
  { version: "1.8.0", title: "List of online halls", changes: [
    { kind: "new", text: "All ten halls with the number of hunters in each. Triangle searches again.", link: feature("List of halls") },
  ] },
  { version: "1.7.2", title: "Boxes that fit in", changes: [
    { kind: "better", text: "The village's item box is one of its barrels, and the hall has the box of your house.", link: feature("Boxes nearby") },
    { kind: "fixed", text: "Titles and chest trembled when the camera moved." },
  ] },
  { version: "1.7.1", title: "Order at the table", changes: [
    { kind: "better", text: "Circle at a table of the hall asks whether to sit or to eat.", link: feature("Meals in the hall") },
    { kind: "fixed", text: "Names flickered, and showed for places behind the camera." },
  ] },
  { version: "1.7.0", title: "Boxes and kitchen where you need them", changes: [
    { kind: "new", text: "An item box beside the village elder, and an item box and kitchen in the Gathering Hall.", link: feature("Boxes nearby") },
    { kind: "new", text: "Others in an online hall see your new equipment and your meal." },
  ] },
  { version: "1.6.0", title: "Felyne skills", changes: [
    { kind: "new", text: "The three skills of a cat with their chances, before you hire it.", link: { href: "/kitchen/", name: "All skills" } },
  ] },
  { version: "1.5.0", title: "Meal forecast", changes: [
    { kind: "new", text: "What two foods do together, before you eat.", link: { href: "/kitchen/", name: "Try the kitchen" } },
  ] },
  { version: "1.4.1", title: "Button pictures", changes: [
    { kind: "fixed", text: "The options showed codes instead of button pictures." },
  ] },
  { version: "1.4.0", title: "Now called MHF1X", changes: [
    { kind: "fixed", text: "Triangle and circle were ignored when tapped for exactly two frames.", link: feature("Buttons that count") },
    { kind: "fixed", text: "Yian Garuga arrived dead in its two quests.", link: feature("Yian Garuga") },
    { kind: "fixed", text: "Friendship stopped growing after a move to another PSP.", link: feature("Friendship") },
    { kind: "better", text: "One larger options screen, the same in towns and quests.", link: feature("One options screen") },
  ] },
  { version: "1.3.0", title: "Options in the game's own menu", changes: [
    { kind: "better", text: "The mod's settings moved into the Options screens, in towns too.", link: feature("One options screen") },
  ] },
  { version: "1.2.0", title: "Event quests and settings", changes: [
    { kind: "new", text: "All 19 event quests of the Japanese version, in English.", link: feature("Event quests") },
    { kind: "new", text: "Settings in the START menu, saved on the memory stick." },
    { kind: "better", text: "Separate icons for the left and the right wing.", link: feature("Breakable parts") },
  ] },
  { version: "1.1.0", title: "Parts that are really broken", changes: [
    { kind: "better", text: "A part goes dark when the game has really broken it, and a dark plate is behind the panel.", link: feature("Breakable parts") },
  ] },
  { version: "1.0.0", title: "The first version", changes: [
    { kind: "new", text: "Monster health and ailments.", link: feature("Monster health") },
    { kind: "new", text: "Breakable parts and damage numbers.", link: feature("Damage numbers") },
    { kind: "new", text: "A patcher in the browser.", link: PATCHER },
  ] },
];

export const KINDS: { kind: Kind; name: string }[] = [
  { kind: "new", name: "New" }, { kind: "better", name: "Better" }, { kind: "fixed", name: "Fixed" },
];

export const anchor = (version: string) => `v${version.replaceAll(".", "-")}`;
export const day = (date: string) => new Date(`${date}T00:00:00Z`).toLocaleDateString("en", { day: "numeric", month: "long", year: "numeric", timeZone: "UTC" });
