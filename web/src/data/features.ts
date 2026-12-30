// What the mod changes, for the features page. The README has the same facts in more detail: keep them in step.

/** A picture of the game: the part of a file in public/screens that starts at x, y and is so wide. */
export interface Shot {
  file: string;
  size: [number, number];
  at: [x: number, y: number, width: number];
}

type Line = [text: string, value?: string, colour?: "note" | "jade" | "most" | "dust" | "ember" | "lit"];

export interface Feature {
  title: string;
  /** One line for the tile. */
  short: string;
  text: string;
  /** Where to switch it in the MHF1X options. */
  option?: string;
  /** A page of this site to try it. */
  link?: { href: string; name: string };
  /** Captured in the game, drawn like its menus, or pictures of the game's models. */
  art: { shot: Shot } | { title: string; lines: Line[] } | { pictures: string[] } | { scene: "damage" | "fps" | "gather" | "angle" | "buttons" };
}

export interface FeatureGroup {
  name: string;
  features: Feature[];
}

const SCREEN: [number, number] = [800, 454];
const WINDOW: [number, number] = [1240, 800]; // of MHX
const PHONE: [number, number] = [800, 1720];
const whole = (file: string, size = SCREEN): Shot => ({ file, size, at: [0, 0, size[0]] });

export const FEATURES: FeatureGroup[] = [
  { name: "Hunt", features: [
    { title: "Monster health", short: "Name, health and bar", text: "Up to three large monsters in your area, with their exact health.", option: "HUD, Monster HP", art: { shot: { file: "hud.png", size: [1010, 246], at: [0, 0, 350] } } },
    { title: "Breakable parts", short: "How much until it breaks", text: "An icon for each part with the damage that is left. Broken parts turn dark. For the tail, only cutting damage counts.", option: "HUD, Breakable parts", art: { shot: { file: "hud.png", size: [1010, 246], at: [340, 0, 330] } } },
    { title: "Ailments", short: "Poison, sleep, capture", text: "How close each monster is to poison, paralysis, sleep and being tranquilized, in percent.", option: "HUD, Ailments", art: { title: "Yian Garuga", lines: [["Sleep", "18%"], ["Poison", "40%"], ["Paralysis", "65%", "note"]] } },
    { title: "Damage numbers", short: "Every hit, by hitzone", text: "Grey, white, gold and orange for ever better hitzones. Elements and ailments have numbers of their own. Online, you see only yours.", option: "HUD, Damage numbers", art: { scene: "damage" } },
    { title: "Sharpness bar", short: "A line in the blade", text: "It gets shorter with each hit. When it runs out, the blade flashes and drops to the next colour.", option: "Hunt, Sharpness Bar", art: { shot: { file: "sharpness.png", size: [640, 480], at: [60, 0, 280] } } },
    { title: "Party health", short: "Your friends' health", text: "Beside their names in an online quest. It works for hunters without the mod too.", option: "Hunt, Party Health", art: { title: "Party", lines: [["Hunter 1", "150/150", "jade"], ["Hunter 2", "88/130", "note"], ["Hunter 3", "24/100", "most"]] } },
    { title: "Hold to gather", short: "One button, held", text: "Hold circle to keep gathering or carving. Supplies come out of the box without a wait.", option: "Play, Hold to Gather and Fast Supplies", art: { scene: "gather" } },
    { title: "Longer carving", short: "75 seconds for giants", text: "Instead of 60, after Lao-Shan Lung and Fatalis, when you hunt alone.", option: "Play, Longer Carving", art: { pictures: ["/game/monsters/lao-shan-lung-small.webp"] } },
    { title: "Quest time", short: "How fast were you?", text: "The time the quest took, under the reward money at its end.", option: "Hunt, Quest Time", art: { title: "Quest complete", lines: [["Reward", "18000z"], ["Quest time", "23:41", "note"]] } },
  ] },
  { name: "Drops", features: [
    { title: "Quest rewards", short: "Every chance, beforehand", text: "Press triangle on a quest at the counter: all it pays, for finishing it and for each broken part.", option: "Hunt, Drop List", link: { href: "/quests/", name: "Quest board" }, art: { shot: whole("chief-gift.png") } },
    { title: "Carves", short: "What each monster gives", text: "For large and small monsters, with the tail on its own. Also from the START menu during a quest.", link: { href: "/monsters/", name: "Monsters" }, art: { shot: whole("large-drops.png") } },
    { title: "Weakness", short: "Hitzones in colour", text: "How much each part takes from every kind of damage, on a drawing of the monster, and how well ailments work.", link: { href: "/monsters/rathalos/", name: "Try it on Rathalos" }, art: { shot: { file: "weakness.png", size: SCREEN, at: [0, 60, 600] } } },
    { title: "Gathering", short: "Area by area", text: "What each area of the map gives, how many places there are and how often each can be used.", art: { shot: whole("gathering.png") } },
  ] },
  { name: "Smith", features: [
    { title: "Materials at the smith", short: "Where to get the rest", text: "Press triangle on a piece at the smith, or in the shop for ready-made gear: what it needs, how many you have, and the best places to get the others.", link: { href: "/weapons/", name: "Weapons" }, art: { title: "Khezu Helm+", lines: [["Pale Bone", "0/1", "lit"], ["Flabby Hide", "26/3", "jade"], ["King Scarab", "12/3", "jade"], ["Lifepowder", "3/2", "jade"]] } },
    { title: "Wishlist", short: "10 pieces, added up", text: "Square on any piece at the smith puts it on the list. It turns green once you have everything for it, and the first line adds up all that is missing, with where to get it. Shared by all your characters.", option: "Hunt, Drop List", link: { href: "/hunter/", name: "Your wishlist" }, art: { title: "Wishlist", lines: [["All that is missing", "", "note"], ["Rathian Heart Mail S"], ["Hi-Metal Vest+", "ready", "jade"], ["Plesioth Cap+", "ready", "jade"]] } },
    { title: "Armor set search", short: "By up to three skills", text: "Choose up to three skills, blademaster or gunner, and the highest rarity. It shows up to 20 sets with the best defense and all their skills, if you like only from pieces you have or can make now. Square puts what you lack on the wishlist.", option: "Hunt, Drop List", link: { href: "/armor/", name: "Try the search" }, art: { shot: whole("armor-sets.png", [960, 543]) } },
    { title: "The smith in a quest", short: "Square in the START menu", text: "Materials, wishlist and armor sets open during a quest too, so you can look up what is still missing where you stand. L and R change the tab.", option: "Hunt, Drop List", art: { title: "START, then square", lines: [["Materials", "", "lit"], ["Wishlist", "3 pieces"], ["Armor Sets", "3 skills"]] } },
  ] },
  { name: "Town", features: [
    { title: "Bigger boxes", short: "Up to 500 places", text: "Three pages instead of one for items and for equipment, and one more with each of the two books. Saves still open in the original game, which shows the first 300.", art: { title: "Item Box", lines: [["Page", "1 of 5", "note"], ["Places", "500"], ["In the original", "100", "dust"]] } },
    { title: "Item sets", short: "Five sets for your pouch", text: "Register what you carry at the item box, and load it again with one press.", option: "Hunt, Item Sets", art: { title: "Item Sets", lines: [["Set 1", "Register", "lit"], ["Set 2", "Load"], ["Set 3", "Load"], ["Set 4", "Empty", "dust"], ["Set 5", "Empty", "dust"]] } },
    { title: "Farm menu", short: "One press for all of it", text: "Harvest everything, plant, fertilize and run the machines from one box, with a report of what you got and paid.", option: "Town, Farm Menu", link: { href: "/farm/", name: "Try the farm menu" }, art: { title: "Kokoto Farm", lines: [["Harvest All", "", "lit"], ["Field 1", "Herb: ready", "jade"], ["Bug Tree", "On"], ["Casting Machine", "On"]] } },
    { title: "Meal forecast", short: "Know before you eat", text: "What two foods do together, and every Felyne skill they can bring, with its chance.", option: "Town, Meal Forecast", link: { href: "/kitchen/", name: "Try the kitchen" }, art: { shot: { file: "meal.png", size: SCREEN, at: [0, 20, 520] } } },
    { title: "Felyne skills", short: "Before you hire", text: "The three skills of each cat, coloured by rarity, with their chances at level 1, 4 and 7.", option: "Town, Felyne Skills", link: { href: "/kitchen/", name: "All 28 skills" }, art: { title: "Felyne chef", lines: [["Ultra Lucky Cat", "30%", "ember"], ["Felyne Defense[Lo]", "35%", "jade"], ["Felyne Throw", "35%"]] } },
    { title: "Boxes nearby", short: "Beside the elder and the shop", text: "The barrel beside the village elder and your house's box in the Gathering Hall are item boxes.", option: "Town, Item Box and Kitchen", art: { shot: { file: "village-box.png", size: [800, 453], at: [150, 60, 620] } } },
    { title: "Meals in the hall", short: "Order at the table", text: "Circle at a table of the Gathering Hall asks whether to sit or to order, also online.", option: "Town, Item Box and Kitchen", link: { href: "/gathering-hall/", name: "Gathering Hall" }, art: { shot: whole("hall-table.png") } },
    { title: "True attack", short: "288 is really 60", text: "The attack the game calculates with, in brackets behind the one it shows.", option: "Game, True Attack", art: { title: "Iron Sword", lines: [["Attack", "288 (60)", "note"], ["Hunter's Knife", "84 (60)"]] } },
    { title: "PS2 bonuses", short: "Without the PS2", text: "What only a link to the PlayStation 2 game unlocked: more equipment in three steps, the farm's extras, and by luck a richer shop, a wandering chef and gifts.", option: "Town, PS2 Bonuses", art: { title: "New at the smith", lines: [["At once"], ["After Horn of the Monoblos"], ["After A Giant Dragon Invades!"]] } },
  ] },
  { name: "Online", features: [
    { title: "Servers in the game", short: "Who is where, before you connect", text: "Every server that answers, with its ping, its place and the hunters in each of the five worlds. A server in your own Wi-Fi is found by itself and shown in blue. X opens its halls.", option: "Town, Online Gathering Hall", link: { href: "/gathering-hall/", name: "Who is online now" }, art: { shot: whole("online-servers.png", [960, 543]) } },
    { title: "List of halls", short: "See who is where", text: "All halls with the hunters in each, on every server that answers, in five worlds. A private code for friends, a search in your Wi-Fi, and help when the connection fails.", option: "Town, Online Gathering Hall", link: { href: "/gathering-hall/", name: "Try the list" }, art: { title: "Online Gathering Hall", lines: [["Gathering Hall A", "0 hunters", "dust"], ["Gathering Hall B", "4 hunters", "lit"], ["Gathering Hall C", "0 hunters", "dust"], ["Gathering Hall D", "1 hunter"]] } },
    { title: "See the others", short: "Before the quest starts", text: "Up to three other hunters appear in the hall as soon as they are there, not only those of your own quest.", art: { pictures: ["/game/armor/male-head-12-small.webp", "/game/armor/male-chest-12-small.webp", "/game/armor/female-chest-6-small.webp"] } },
    { title: "Event quests", short: "All 19, in English", text: "The quests that Japan could download, on the Gathering Hall's list, with new English texts.", link: { href: "/quests/", name: "Quest board" }, art: { title: "Event quests", lines: [["The Raging Yian Garuga", "7★"], ["Legend of the Black Dragon", "5★"], ["The Wrath of Calamity", "8★", "note"]] } },
    { title: "Treasure hunts alone", short: "All five, offline", text: "Treshi offers them without a connection too, once your story has reached them.", option: "Hunt, Treasure Hunts", art: { shot: { file: "treasure-card.png", size: SCREEN, at: [200, 40, 600] } } },
  ] },
  { name: "MHX Connect", features: [
    { title: "MHX on your phone", short: "Android, no PC needed", text: "Swipe to your game, see who is online, and press Play. MHX sets your name and the server in PPSSPP and starts the game with it. It works alone, without a PC.", link: { href: "/mhx/", name: "Get MHX for Android" }, art: { shot: { file: "mhx-phone-play.jpg", size: PHONE, at: [0, 130, 800] } } },
    { title: "Your phone as the server", short: "Wi-Fi or its own hotspot", text: "One switch, and hunters in your Wi-Fi or on your hotspot join your phone, even without the internet. Others with MHX find it by themselves, and it goes on while you play.", link: { href: "/mhx/", name: "Get MHX for Android" }, art: { shot: { file: "mhx-phone-server.jpg", size: PHONE, at: [0, 130, 800] } } },
    { title: "Four games, one Play button", short: "On Android and Windows", text: "Freedom, Freedom 2, Freedom Unite and Portable 3rd, each with all your versions. Choose your hunter's name and a server: MHX writes both into PPSSPP and starts the game.", link: { href: "/mhx/", name: "Get MHX" }, art: { shot: { file: "mhx.png", size: WINDOW, at: [0, 60, 900] } } },
    { title: "All servers with their halls", short: "Ping, hunters and names", text: "Public servers with their ping, how full they were at the last looks, and who is in which hall. Click a heading to sort.", link: { href: "/mhx/", name: "Get MHX" }, art: { shot: { file: "mhx-online.png", size: WINDOW, at: [0, 60, 900] } } },
    { title: "Your PC as the server", short: "Wi-Fi, Ethernet, hotspot", text: "One switch, and every network of your PC has its address to copy. Phones and other PCs join without the internet. It also finds other servers around you.", link: { href: "/mhx/", name: "Get MHX" }, art: { shot: { file: "mhx-local.png", size: WINDOW, at: [0, 60, 900] } } },
    { title: "Add any server", short: "In three steps", text: "Enter an address, and MHX checks that it answers and looks for its live data by itself.", link: { href: "/mhx/", name: "Get MHX" }, art: { shot: { file: "mhx-add.png", size: WINDOW, at: [300, 215, 640] } } },
    { title: "Who came and left", short: "With a message, if you like", text: "A list of the hunters who came online and left, by hall and server. It can tell you when somebody arrives.", link: { href: "/mhx/", name: "Get MHX" }, art: { shot: { file: "mhx-activity.png", size: WINDOW, at: [0, 60, 760] } } },
  ] },
  { name: "Feel", features: [
    { title: "60 FPS (test)", short: "Twice the pictures", text: "One picture between every two of the game's 30, so movement gets smooth. Speed, hits and timers stay as they are. Off until you turn it on.", option: "View, 60 FPS", art: { scene: "fps" } },
    { title: "Camera and map", short: "Wider view, smaller map", text: "A view of 58 or 65 degrees instead of 50, the camera's height when a quest starts, and three sizes for the map.", option: "View", art: { scene: "angle" } },
    { title: "Buttons that count", short: "No more lost taps", text: "The original loses very short taps, and triangle and circle when you tap them for exactly two frames. Now every press counts.", art: { scene: "buttons" } },
    { title: "Yian Garuga", short: "Arrives alive", text: "It no longer arrives dead in its two quests, and a save with that problem is repaired.", link: { href: "/monsters/yian-garuga/", name: "Yian Garuga" }, art: { pictures: ["/game/monsters/yian-garuga-small.webp"] } },
    { title: "Friendship", short: "Keeps growing", text: "It keeps growing with the same hunter on another PSP or emulator, after you have exchanged Guild Cards once more.", art: { title: "Guild Card", lines: [["Friendship", "★★★☆☆", "note"], ["New device", "still friends", "jade"]] } },
    { title: "One options screen", short: "In START, everywhere", text: "Every feature can be switched, in towns and in quests, and your choices are kept.", art: { shot: whole("options.png", [710, 422]) } },
  ] },
];
