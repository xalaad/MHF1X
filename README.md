<div align="center">

# MHF1X

**Monster Hunter Freedom, with everything the game never told you**

A free mod for Monster Hunter Freedom 1 (PSP, USA, ULUS-10084), and a complete guide to the game

[![Website](https://img.shields.io/badge/website-mhf1x.vercel.app-24b152?style=for-the-badge)](https://mhf1x.vercel.app)
[![Version](https://img.shields.io/badge/version-1.25.0-e3c33a?style=for-the-badge)](https://mhf1x.vercel.app/changelog/)
[![License](https://img.shields.io/badge/license-MIT-7a5243?style=for-the-badge)](LICENSE)

[**Patch your game**](https://mhf1x.vercel.app/patcher/) · [**MHX Connect for Android**](https://mhf1x.vercel.app/download/MHX.apk) · [**for Windows**](https://mhf1x.vercel.app/download/MHX.zip) · [Monsters](https://mhf1x.vercel.app/monsters/) · [Quests](https://mhf1x.vercel.app/quests/) · [Weapons](https://mhf1x.vercel.app/weapons/) · [Armor](https://mhf1x.vercel.app/armor/) · [Items](https://mhf1x.vercel.app/items/) · [Kitchen](https://mhf1x.vercel.app/kitchen/) · [Changelog](https://mhf1x.vercel.app/changelog/) · [Releases](https://github.com/xalaad/MHF1X/releases)

</div>

[![The title page of the website](docs/site-home.jpg)](https://mhf1x.vercel.app)

**New: SOS flares.** Call for help in the middle of a hunt, and hunters from every world and server can come to your side. [How it works](#sos-flares-and-quest-boards)

**The mod** is built into the game itself: no cheat codes, no plugins. Patch your ISO once and play it in PPSSPP. Almost
everything can be switched off in the game.

- [SOS flares and quest boards](#sos-flares-and-quest-boards): see every open quest, and join one that is already running
- Monster HP, breakable parts, status buildup and damage numbers in the hunt
- Every drop, reward and weakness with its real chance, right at the quest counter
- [At the smith](#materials-wishlist-and-armor-sets), triangle opens three new screens, also in a quest:
  - **Materials**: what a piece needs, what you have, and the best place to get the rest
  - **Wishlist**: up to 10 pieces, with everything that is missing added up
  - **Armor sets**: every way to get up to three skills, with the needed pieces only, if you like only from what you can make now
- Bigger boxes, item sets, a one-press farm, and the kitchen's skill chances
- The 19 event quests of the Japanese version, in English, and treasure hunts offline
- An online screen with halls, worlds and servers and who is there, and fixes for three of the game's own bugs

**[MHX Connect](#mhx-connect)** is an app for Android and Windows for playing together: it shows who is on which server, runs a server for your own
network, and starts the game.

**The website** is a guide with the game's own numbers: 265 quests, 45 monsters to turn in 3D, 667 items, 488 weapons with
their upgrades, 1,357 pieces of armor, the kitchen, and a patcher that runs in your browser.

| | |
|---|---|
| ![All monsters by their kind](docs/site-monsters.jpg) | ![The quest board](docs/site-quests.jpg) |
| Monsters by kind and by what they are weak to, or side by side in their real size | Every quest in one list, by rank, stars, monster and place, with all that the chosen one gives at the side |
| ![Hitzones of Rathalos on the website](docs/site-monster.jpg) | ![A quest with its rewards on the website](docs/site-quest.jpg) |
| Turn a monster and touch a part to see how much it takes, and every drop with its chance in each rank | Every quest with its rewards, drops, gathering points and supplies |
| ![A weapon in 3D with its sharpness, its materials and its upgrades](docs/site-weapon.jpg) | ![A hunter in armor with the skills of the set](docs/site-armor.jpg) |
| Each weapon on one screen: 3D, sharpness with what Sharpness +1 adds, every step to it and the best quests for its materials | Dress the hunter, see what every piece needs, and mix pieces of all sets for up to three skills |
| ![All great swords on one board, joined by their upgrades](docs/site-board.jpg) | ![The page of a hunter with a wishlist](docs/site-hunter.jpg) |
| All weapons of a class on one board. Point at one to see its materials | Load your save to see your hunter, what the smith can make from your box, and which quests to do for your wishlist |
| ![Every way to Guard +1 with the needed pieces only](docs/site-skill.jpg) | ![An item with its effect and every place to get it](docs/site-items.jpg) |
| Name up to three skills, and see the sets that bring them, the easiest to make first | Every item with its effect in numbers, all places to get it and what it is used for |
| ![The menu by its real names, the cats, the chance of each skill, and what all 28 Felyne skills do](docs/site-kitchen.jpg) | ![Each server with its worlds and halls](docs/site-hall.jpg) |
| Put two foods on the table to see their effect. Your own cats come from your save, or try some that know the skill you want | Who is online now, on which server and in which hall. Add your own server too |
| ![The menu with all ranks and stars](docs/site-menu.jpg) | ![The farm with its fields and machines](docs/site-farm.jpg) |
| Every rank and star is one click away | Try the farm menu of the mod, and see what to plant |
| ![The best features by kind, on the home page](docs/site-show.jpg) | ![All features of the mod](docs/site-features.jpg) |
| The best features by kind, on the home page | All features of the mod and of MHX Connect by kind, each with a picture or a drawing |
| ![The page of MHX](docs/site-mhx.jpg) | ![Going online in the game](web/public/screens/live/servers.webp) |
| MHX, to play every Monster Hunter of the PSP together | The list of servers in the game itself |

## Quick guide

1. Get an ISO of your own disc: USA, ULUS-10084, unmodified. [Details](#install)
2. Open the [patcher](https://mhf1x.vercel.app/patcher/), choose the ISO, and save the new one.
3. Open the new ISO in PPSSPP and load your save **in the game**, not a savestate.
4. In the village, press START and choose **MHF1X Options** to pick what you want to see.
5. Press triangle on a quest at the counter for its drops, and on a weapon at the smith for its materials.

## What is new in 1.25.0

- **[SOS flares](#sos-flares-and-quest-boards)**: call for help from the START menu, in the hall or in a hunt. Hunters in every world and on every public server see it in the game, on the website and in MHX.
- **Join a running hunt**: helpers start at the camp with the host's time left.
- **Quest boards** in the village and in the Gathering Hall list every open quest of your server, also those of your private world.
- **Change World**: a Felyne in the hall shows who is where, and takes you there.
- **[Input Buffer](#controls-and-camera)**: an attack or roll pressed a little too early is no longer lost.
- **[Camera](#controls-and-camera)**: distance and turn speed, each in four steps.
- **Faster loading**: the next area in about 1 second instead of 4.
- **[Options](#options)** in seven groups, with a default for each and a mark on what you have changed.
- **MHX 1.4** shows SOS flares and quests with a message for new ones, and always offers to patch again or look for a new patch.
- Fixed: a quick second press was lost, hunters could be invisible to each other in an online hall, and a crash of the original game at the edge of a map.

For SOS flares, quest boards and joining a running hunt, everybody needs 1.25.0.

## What was new in 1.24.0

- **Small monsters are the same for everybody**: in the original game each player sees their own Aptonoth or Velociprey, which walk, attack and die in other places than on the others' screens. Now they are in the same place, do the same, and fall the same way. It works between hunters who have this version. With anybody else it stays as in the original.

## What was new in 1.23.0

- **Signal and ping** of each hunter before the names, in an online Gathering Hall and in a quest. Both hunters need the mod. Alone or offline, nothing is shown.
- **Smoother walking in the online hall**: hunters no longer cut corners or move in jumps on the others' screens. Everybody needs the new version for it.
- **MHX 1.3**: its server now carries the hunts itself, so devices that cannot reach each other directly can play together. Update MHX on every device, and choose the server in MHX again.
- On a server run by **MHX 1.3**, halls no longer show hunters who are gone. That could keep two people in the same hall from seeing each other.

### 1.22.1

- **60 FPS**: no more flicker on bodies and arms while running in town, on the lines of menus, and in the opening movie. It now starts when your hunter is loaded.
- **MHX makes the modded game itself**: one button takes your original ISO and the patch from the website, on the phone and on the PC, and later updates it, patches it again or deletes the old one. Your original is never touched.
- **MHX 1.2 on the phone** is easier to use: Play covers nothing any more, panels follow your finger, and all files of a game are in one place.
- **MHX for Windows** can open its own Wi-Fi, for a PC on a cable or without any network, and says when the firewall keeps guests out.

### 1.22.0

- [**60 FPS**](#60-fps) is made anew: monsters, hunters, the camera, menus and numbers all move smoothly. Still a test, and off at first.
- **Roll Protection**: how long a roll or hop keeps you safe. Auto keeps the original at 30 FPS and gives you more with 60 FPS.
- For developers: a [debug build](CONTRIBUTING.md#debug-builds) with a table and a log of every movement, attack and dodge.

### 1.21.6

- The **armor search** shows every way to get your skills, with the needed pieces only. The other places say Any, and
  each piece can be changed for another that fits. The website's search does the same.
- Long lines in Materials move to their end and back, the Wishlist button no longer covers the help text, and the
  online screen shows the right time for the first server.

## What was new in 1.21.5

- Going online opens [one screen](#online): choose a server that answers, then a world and a hall with everybody's name.
- Five worlds of ten halls: Public, Low Rank, High Rank, Events, and Private with a five-letter code for your friends.
- Another server? A card shows the one address to enter in PPSSPP, and joins by itself when you come back.
- A search for a server in your own Wi-Fi, and help that checks your connection and says what to do.

All versions: [on the website](https://mhf1x.vercel.app/changelog/), in [CHANGELOG.md](CHANGELOG.md), or as a
[feed](https://mhf1x.vercel.app/changelog/feed.xml). To update, patch your original ISO again.

## Contents

- [SOS flares and quest boards](#sos-flares-and-quest-boards): call for help, answer a call, join a running hunt
- [In a hunt](#in-a-hunt): monster HP, breakable parts, damage numbers, sharpness, party ping
- [Drop list](#drop-list): rewards, drops, gathering and weaknesses of every quest, with chances
- [Materials, wishlist and armor sets](#materials-wishlist-and-armor-sets): where to get what a piece needs
- [In town](#in-town): bigger boxes, item sets, farm menu, meal and Felyne skills, item box and kitchen where you need them
- [Controls and camera](#controls-and-camera), [60 FPS](#60-fps), [quests](#quests), [online](#online), [MHX Connect](#mhx-connect), [bug fixes](#bug-fixes) and [options](#options)
- [Install](#install) and [problems](#problems)
- [The website](#the-website), [building the mod](#build) and [the project's files](#files)

## SOS flares and quest boards

| | |
|---|---|
| ![SOS Flare Fired: hunters everywhere can see your call](web/public/screens/live/sos-fired.webp) | ![A notice in the village: Aoratos needs help](web/public/screens/live/sos-notice.webp) |
| **Fire a flare**: START, Fire SOS Flare | **Others see it** in every world, on every public server |
| ![The list of flares with the quest's paper](web/public/screens/live/sos-list.webp) | ![A quest that two hunters are in, with its time left](web/public/screens/live/joined.webp) |
| **Answer it**: START, SOS Flares, then X | **Join them**, also in the middle of the hunt |

**Need help?** Post a quest in an online hall, or go on a hunt with one. Then press START and choose **Fire SOS Flare**. It burns until
the party is full, the quest ends or you put it out with the same row. It is not for private worlds or quests with a
password, and not for the last 10 minutes.

**Want to help?** A notice in towns says who needs help. START, **SOS Flares** opens the list with the quest's paper, its drops
and its hunters, and X takes you there. If the flare is on another server, a card shows the address for PPSSPP; MHX sets
it for you. The [website](https://mhf1x.vercel.app/sos/) shows the same flares live.

**Quest boards**: one beside the village elder, one in the Gathering Hall. They list the open quests of all worlds on your
server, with their hunters and the time left. A quest with a password is marked, and X asks for it. The quests of a private
world are shown only to those who have set its code.

![The quest board with a quest's paper](web/public/screens/live/quest-board.webp)

**Joining a running hunt**: you start at the camp with the host's time left. Monsters are as hurt as they were. The last 10
minutes of a quest are closed.

**Change World**: the Felyne beside the hall's quest board shows who is in which world and hall, takes you there without
going back to the village, and changes your secret code.

![Change World: the worlds and their halls](web/public/screens/live/change-world.webp)

What others can see: your hunter's name, the quest, the hall and the server. **Show my Quests** in the options hides your
quests from the boards, and a flare is always your own choice. How the service works, and what it keeps:
[sos/README.md](sos/README.md).

## In a hunt

![A hunt against two Gravios, with their health at the bottom left](web/public/screens/live/fight.webp)

| | |
|---|---|
| ![A hit on Yian Kut-Ku shows 68, and 12 for its element](web/public/screens/live/damage.webp) | ![The panel with three monsters, their ailments and parts](web/public/screens/live/ailments.webp) |
| Damage numbers: orange is the best hitzone, and the smaller number is the element | The panel staged with test monsters, to show ailments and every kind of icon |
| ![The quest time under the reward money](web/public/screens/live/time.webp) | ![The Controls group: Input Buffer, Roll Protection, Hold to Gather, Fast Supplies and Longer Carving](web/public/screens/live/play.webp) |
| The quest time, under the reward money | The Controls group of the options |

- **HP panel**: name, HP and bar of up to three large monsters in your area.
- **Status buildup**: poison, paralysis, sleep and tranquilizer, in percent.
- **Breakable parts**: an icon per part with the damage left until it breaks. Broken parts turn dark. For the tail,
  only cutting damage counts.
- **Damage numbers** on every hit, coloured by how good the hitzone is, with separate numbers for elemental damage
  and status. Online, you see only your own.
- **Party ping**: signal bars and the ping in milliseconds before each name, in an online quest and in an online hall.
  It is measured between hunters who have the mod; for others it shows a dash. The green line under a name is the health.
- **Quest time**: how long the quest took, under the reward money at its end.
- **Hold to gather**: hold circle to keep gathering or carving, instead of pressing it for each item. Square stands up.
- **Fast supplies**: no wait after each item from the supply box.
- **Longer carving**: 75 seconds instead of 60 after Lao-Shan Lung and Fatalis. Only alone: in an online quest the
  others' games end it after 60.

| Number | Meaning |
|---|---|
| grey, white, gold, orange | raw damage on a hitzone under 25, 25-44, 45-69, 70 and up |
| red, blue, pale yellow, pink | fire, water, thunder, dragon |
| `+n` in purple, yellow, light blue, green | poison, paralysis, sleep, tranquilizer |

**Sharpness bar**: a line in the blade beside the clock gets shorter with each hit. When it runs out, the blade
flashes and drops to the next color.

![The line in the blade gets shorter, here enlarged](web/public/screens/live/sharpness.webp)

*The blade is enlarged in this picture.*

## Drop list

Press triangle on a quest at the counter, or open it from the START menu during a quest.

![An event quest at the counter with the Drops button](web/public/screens/live/events.webp)

![All that a quest pays, with every chance](web/public/screens/live/rewards.webp)

L and R change the tab. If the list on the left has more than 11 rows, square turns the page.

**Rewards** shows what the quest gives, for finishing it and for each broken part. The yellow line names the item you
always get; the chances are for the others. In a treasure hunt, each points row you reach pays out. Three village
quests also have a gift that the Village Chief gives once, when you talk to them afterwards:

![The gift of the Village Chief](web/public/screens/live/chief-gift.webp)

![The points rows of a treasure hunt, on two pages](web/public/screens/live/treasure-rewards.webp)

**Large drops** and **Small drops** show what carving gives, with the tail on its own.

![Drops of a large monster](web/public/screens/live/carves.webp)

**Gathering** shows what each area of the map gives, how many places there are and how often each can be used.
Left and right go to the next area.

![Gathering places of an area](web/public/screens/live/gathering.webp)

**Weakness** shows how much each part of a large monster takes from every kind of damage, and its best element. The
drawing is colored by the chosen kind; left and right change it. Square shows how well poison, paralysis and sleep
work, and whether the monster can be captured.

![Weakness of Crimson Fatalis](web/public/screens/live/weakness.webp)

The 18 drawings, colored by cutting damage: grey takes little, white some, gold much, orange most.

![The drawings of all monsters](web/public/screens/live/monsters.webp)

## Materials, wishlist and armor sets

Press triangle on a weapon or a piece of armor at the smith, in the lists to create and to upgrade, or in the
shop that sells them ready-made. In a quest,
press square in the START menu. L and R change the tab.

| Screen | Opens with | Then |
|---|---|---|
| Materials | triangle on a piece at the smith or in the shop | square puts the piece on the wishlist |
| Wishlist | L or R from there | X shows where to get what is missing |
| Armor sets | L or R from there | choose up to three skills, then search |

**Materials** lists what the piece needs and how many you have, in the box and the pouch together. Beside it is where
to get the chosen one: monsters to carve or break, quests that give it, areas to gather in, and what to combine, the
best chance first. The word in brackets is the level of the quests. Square puts the piece on the wishlist.

**Wishlist** keeps up to 10 pieces, green when you have everything for them. Its first line adds up all that is
missing. X shows where to get it. The list is in a file of its own on the memory stick, for all your characters.

**Armor sets** finds every way to get up to three skills you choose, for blademasters or gunners, up to a rarity. It uses
what the smith makes and what you have, or if you like only what you can make now. A way has only the pieces that are
needed, the easiest to get first. The other places say "Any piece": wear what you like there, if it takes no points
away. L and R show the next way, up and down choose a place, left and right change its piece for another that fits.
All skills are shown, the bad ones too. Square puts the pieces you lack on the wishlist. Up to 1,000 ways are listed:
one skill alone has at most 932.

| | |
|---|---|
| ![What a piece needs, and where to get the chosen material](web/public/screens/live/materials.webp) | ![The wishlist with all that is missing](web/public/screens/live/wishlist.webp) |
| Materials: what is missing, and the best places for it | Wishlist: green once you have everything, and all that is missing in one list |

The Drop List option switches these screens too.

The website does the same, with your save if you like: [mix a set by skill](https://mhf1x.vercel.app/armor/) and
[keep a wishlist](https://mhf1x.vercel.app/hunter/) with the best quests for it.

| | |
|---|---|
| ![Every way to a skill, with the needed pieces, and Any for the rest](docs/site-skill.jpg) | ![A wishlist with the best quests for its materials](docs/site-hunter.jpg) |
| Sets for the skills you want, by where their materials come from | A wishlist, what it needs, and which quests to do first |

## In town

- **Bigger boxes**: the item box and the equipment box have three pages instead of one, and each of the two books adds
  another, up to 500 places. A save still opens in the original game, which shows the first 300.
- **Item sets**: five sets for your pouch in the menu of the item box, to register and load.
- **Item box and kitchen where you need them**: the barrel at the fence beside the village elder, and the box of your
  house beside the shop in the Gathering Hall. At the hall's tables, circle asks whether to sit or to order a meal.

  | | |
  |---|---|
  | ![The barrel beside the elder is an item box](web/public/screens/live/barrel.webp) | ![The item box and the farm box in the Gathering Hall](web/public/screens/live/boxes.webp) |
  | The barrel beside the elder | The item box and the farm box in the hall |
  | ![A table in the Gathering Hall](web/public/screens/live/table.webp) | ![Five item sets, with what is missing in red](web/public/screens/live/sets.webp) |
  | A table in the hall | Item sets: red is what your box lacks |

- **Kokoto Farm menu**: the item box at the farm's entrance runs the whole farm, and so does another in the Gathering
  Hall, between the tables and the quest board.
  - *Harvest All* collects everything that is ready into your item box: ore, insects, mushrooms, honey, crops, all your
    casts for fish, and the three machines. A report lists what you got and what it cost.
  - *Fields*: choose a seed with left and right, plant with cross, fertilize with square, or do both for all fields
    with triangle.
  - *Machines*: the bug tree (300z), the casting machine (3 Nets) and the mining bomb (your best Barrel Bomb). Cross
    switches one off or on for Harvest All. One you can't pay for is skipped.
  - Seeds, fertilizer, Nets and bombs come from the item box first, then from your pouch.
- **Felyne Skills**: the three skills of each cat, coloured by rarity, with their chances at level 1, 4 and 7. Shown
  when you hire or dismiss cats, and in the kitchen's Felyne Shift.
- **True attack**: behind the attack of a weapon, in brackets, the one the game calculates with: a Great Sword's 288 is
  really (60), and a Sword and Shield's 84 is (60) too. In the weapon's window and on the status pages.
- **PS2 bonuses**: what the original only unlocked by a link to the PlayStation 2 game. More equipment to craft in three
  steps (at once, after "Horn of the Monoblos", after the 5-star "A Giant Dragon Invades!"), the farm's extras, and by
  luck after a quest: more items in the shop, a wandering chef, a gift from the old lady.
- **Meal Forecast**: while you order at the Felyne Kitchen, a box shows what the two foods do (health, stamina, attack,
  defense) and which Felyne skills they can bring, each with its chance.

| | |
|---|---|
| ![The farm menu](web/public/screens/live/farm.webp) | ![The report after Harvest All](web/public/screens/live/report.webp) |
| The farm menu, before Harvest All | Its report: 63 items, and what the machines cost |
| ![The Meal Forecast in the kitchen](web/public/screens/live/meal.webp) | ![The three skills of a cat](web/public/screens/live/felyne.webp) |
| Meal Forecast: both foods, and each skill with its chance | Felyne Skills: coloured by rarity, at level 1, 4 and 7 |

![The status page: attack 888, and 185 in brackets](web/public/screens/live/attack.webp)

*True attack: this Great Sword shows 888, and the game calculates with 185.*

## Controls and camera

**Input Buffer**: the original game forgets an attack or a roll that you press while your hunter is still busy. Now the last
press is remembered for a moment and comes as soon as the game allows it. Nothing gets faster or stronger.

| Choice | Remembers a press for |
|---|---|
| Off | not at all, as in the original |
| Short | 0.20 s |
| Normal | 0.33 s |
| Long | 0.50 s |

**Camera**: as in the original until you change it.

- **Camera Distance**: Close, Normal, Far and Farther, up to half as far again. Walls still bring it closer.
- **View Angle**: 50, 58 or 65 degrees.
- **Camera Height** when a quest starts, and **Turn Speed** in four steps.
- **Map Size** in the Display group: Normal, Medium or Small.

![The Camera group of the options](web/public/screens/live/options-camera.webp)

## 60 FPS

An option, off at first, and still a test. The game runs at 30 frames a second, and everything in it counts those
frames. So the mod leaves them alone and draws one picture between every two, with everything halfway. Movement and
camera get smooth; speed, hits, timers and online play stay the same. It costs twice the drawing work, and goes back to 30
by itself when that takes too long.

Your buttons feel the same. Measured on PPSSPP for Windows, from the button to the first picture of a dodge: 99 ms at
30 FPS, 91 ms at 60. The finished picture comes after 99 and 107 ms.

**Roll Protection** in the Controls group sets how long nothing can hit you at the start of a roll or hop:

| Choice | Safe for | At 30 frames a second |
|---|---|---|
| Normal | 0.20 s | 6 frames, as in the original |
| Longer | 0.27 s | 8 frames |
| Long | 0.33 s | 10 frames |
| Auto | Normal at 30 FPS, Long with 60 FPS | |

The roll's length, distance and stamina never change, and it counts for your own hunter only.

![The System group with 60 FPS on](web/public/screens/live/fps.webp)

## Quests

- **Treasure hunts offline**: Treshi in the Gathering Hall offers all five without a connection too, once your story
  has reached them.

  ![A treasure hunt at Treshi, without a connection](web/public/screens/live/treasure.webp)

- **Event quests**: the 19 quests the Japanese version offered as downloads, on the Gathering Hall's quest list, with
  new English texts.

## Online

| | |
|---|---|
| ![The servers that answer, with their hunters in each world](web/public/screens/live/servers.webp) | ![The halls of a server](web/public/screens/live/halls.webp) |
| The servers that answer, with the hunters in each world | The halls of a server. The names of these players are blurred |

- **Servers**: only servers that answer, with their connection and the hunters in each world. The yellow mark is
  the one PPSSPP uses. It looks for a server in your Wi-Fi by itself and shows it in blue; square looks again.
- **Halls**: left and right change the world, and each hall shows its hunters as lights, with their names beside.
  Public is the game's own world, where players without the mod are too. Low Rank, High Rank and Events are for players
  with it, by what they like to hunt; nothing checks that. Private is only for friends with your code.
- **Another server**: a game cannot change PPSSPP's server, so a card shows the address to enter there. It notices the
  change by itself and opens the hall.
- **MHX Connect**: [the app](#mhx-connect) for Android and Windows shows the servers beside the game, runs one for your
  own network, and starts the game.
- **Who is online**: the website's [Gathering Hall](https://mhf1x.vercel.app/gathering-hall/) shows the same servers and halls live.
- **Help**: checks this device and your server, and has short steps for playing online, in one Wi-Fi, or without internet.
- To count hunters, the screen asks these servers directly, as a visitor named MHF1X, and visits each open hall for a
  moment. It looks up their addresses at 1.1.1.1 or 8.8.8.8.
- **See the others in the hall**: up to three other hunters are drawn as soon as they are there, also those without
  the mod. The original game shows only the ones in your own quest. A hall takes 10 hunters.
- **New equipment**: change it at the hall's item box, and others with this mod see it at once. Without the mod, their
  game ignores the message and keeps your old look.

## MHX Connect

A free app for every Monster Hunter on the PSP, played together on PPSSPP: Freedom, Freedom 2, Freedom Unite and
Portable 3rd. Made by Aoratos.

| [**Download for Android**](https://mhf1x.vercel.app/download/MHX.apk) | [**Download for Windows**](https://mhf1x.vercel.app/download/MHX.zip) |
|---|---|
| Android 8 or newer. Works alone, without a PC | Windows 10 and 11. Unpack it and start `MHX.exe` |

### On Android

| ![Swipe to a game and press Play](web/public/screens/mhx-phone-play.jpg) | ![SOS flares and running hunts](web/public/screens/mhx-phone-sos.jpg) | ![The halls of a server](web/public/screens/mhx-phone-halls.jpg) | ![The phone as the server](web/public/screens/mhx-phone-server.jpg) |
|---|---|---|---|
| **Play**: swipe to your game | **SOS**: who needs help now | **Online**: who is in which hall | **Nearby**: your phone as the server |

1. Open `MHX.apk`. Android asks once if your browser may install apps, and Play Protect may warn, because it is not from
   a store.
2. Open PPSSPP's folder and the one with your games. PPSSPP has to keep its files in a folder you chose: its private one
   is closed to other apps. You can change that in PPSSPP under Settings, System.
3. Enter your name, choose a server and press **Play**. If name or server are new, MHX asks you to close PPSSPP first,
   because PPSSPP reads its settings only when it starts.

**The mod, without a PC**: with your original ISO (USA) in the folder of your games, choose Freedom and press
**Get MHF1X**. MHX loads the newest patch from the website, makes the new game beside your original or in another open
folder, and checks every part of it. It needs 750 MB. When a new version is out, the same place says **Update to**,
with the newest one **Patch it again**. The round arrow beside it looks for a new patch at once.

**SOS**: all flares and quests to join, live. **Join** sets the server and starts your game. Switch on **Tell me about new flares**
to get a message, also while MHX is closed. To fire a flare yourself, use the game: START, Fire SOS Flare.

<img src="web/public/screens/mhx-phone-patch.jpg" width="300" alt="Before a game is made: from the original to the new file, and what happens to the old version">

**The files of a game**: the line with its version, under the picture, opens them. Choose which one you play, delete a
version with the mod, or press **Patch it again** if a file is damaged. An old version goes only when the new one has passed
every check, and MHX never deletes an original.

**Your phone as the server**: switch it on under Nearby, in a Wi-Fi or on the phone's own hotspot. It goes on while you
play, with a line among your notifications. Others with MHX find it by themselves; without it, they enter the address it
shows in PPSSPP. How it is built: [mhx/android](mhx/android/README.md).

### On Windows

![MHX: the four games, the hunter, the server and Play](web/public/screens/mhx.png)

![SOS flares and hunts to join](web/public/screens/mhx-sos.png)

1. Close PPSSPP and start MHX. It finds PPSSPP and your ISOs. If one is missing, choose **Add an ISO**.
2. Choose one of the four games, your hunter's name and a server. If you have several ISOs of a game, pick one under
   **Version**: the newest mod is on top, your original at the end.
3. Press **Play**. MHX saves the name and the server in PPSSPP and starts the game.

No MHF1X yet, or an older one? Press **Get MHF1X** beside the picture of the game: MHX makes it from your original ISO.
With the newest one there, the same button says **Patch it again**, and the one beside it looks for a new patch. **Delete** removes a version with the mod, never an
original.

| | |
|---|---|
| ![All servers with ping, hunters and halls](web/public/screens/mhx-online.png) | ![The server of the PC on each of its networks](web/public/screens/mhx-local.png) |
| **Online**: who is on which server and in which hall | **Local network**: your PC as the server |
| ![A new server is checked](web/public/screens/mhx-add.png) | ![Who came and left](web/public/screens/mhx-activity.png) |
| **Add a server**: checked for you in three steps | **Activity**: who came and left |

The hunters in these pictures are made up.

- **Play**: one tile for each game. Games you don't have are pale.
- **Online**: all public servers with their ping, hunters and halls. Click a heading to sort. **Add a server** takes any
  other address in three steps.
- **SOS**: flares and running hunts, live. **Join** sets the server and starts your game. It can tell you about a new flare
  with a small window, and stays quiet while you play if you like.
- **Local network**: a server on your PC for your own network, on Wi-Fi, Ethernet, a hotspot or several at once, with the
  address to enter on the phone. It also finds other servers around you.
- **Activity**: who came and left, with a message when a hunter comes online if you want one.
- **Keys**: Q and E change the tab, F5 refreshes, F9 plays. A controller works too.

MHX has nothing to do with Capcom. The title pictures of the games in it belong to Capcom.

Windows may warn about an unknown publisher, because the program is not signed. When you switch the server on, the firewall
asks once: allow it for private and public networks. If it still keeps guests out, MHX says so, and **Let guests in** changes
it. When the PC is on a cable and the phones do not find it, or there is no network at all, switch on **Own Wi-Fi of this PC**:
the phones join it with the name and password shown there. The PC needs Wi-Fi for that, but no connection and no internet.
Only devices of the networks you switched on get in. How it is built:
[mhx/windows](mhx/windows/README.md).

## Bug fixes

- Triangle and circle are no longer ignored when you tap them for exactly two frames.
- Very short taps, and two quick presses in a row, are no longer lost between two frames.
- A hunter who enters an online hall is no longer invisible to others, and no longer seems to be alone.
- A crash at the edge of a map, which the original has too.
- Yian Garuga no longer arrives dead in "The Rage of Yian Garuga" and "Revenge of the Garuga". A save that already has
  this problem is repaired the next time you take the quest.
- Friendship keeps growing with the same hunter on another PSP or emulator. Friends have to exchange Guild Cards again
  once, because their old card still has the old address.

## Options

START, **MHF1X Options**, the same in towns and in quests. L and R change the group, X or left and right change a setting, and
square puts it back to its default. An orange mark shows what you have changed. Your choices are kept.

![MHF1X Options in the START menu](web/public/screens/live/menu.webp)

![MHF1X Options](web/public/screens/live/options.webp)

| Group | Option | Default |
|---|---|---|
| Monster | Monster HP, Ailments, Breakable parts, Damage numbers, Ailment numbers | On |
| Monster | Panel background: Off, Low, Mid, High | Mid |
| Display | Sharpness Bar, Quest Time, True Attack | On |
| Display | Map Size: Normal, Medium, Small | Normal |
| Display | Status Display, Map Display | the game's own options |
| Camera | Camera Distance: Close, Normal, Far, Farther | Normal |
| Camera | View Angle: Normal, Wide, Wider | Normal |
| Camera | Camera Height: Low, Normal, High | Normal |
| Camera | Turn Speed: Slow, Normal, Fast, Faster | Normal |
| Camera | Camera Type, Camera Direction | the game's own options |
| Controls | Input Buffer: Off, Short, Normal, Long | Normal |
| Controls | Roll Protection: Normal, Longer, Long, Auto | Auto |
| Controls | Hold to Gather, Fast Supplies, Longer Carving | On |
| Controls | Targeting | the game's own option |
| Online | Gathering Hall: Manual shows the online screen, Auto lets the game pick a hall | Manual |
| Online | Show my Quests, SOS Notices, Party Ping | On |
| Town | Item Box and Kitchen, Item Sets, Farm Menu, Meal Forecast, Felyne Skills, Treasure Hunts | On |
| System | 60 FPS (test) | Off |
| System | Drop List, PS2 Bonuses | On |

## Install

You need your own copy of the game as an ISO: ULUS-10084, version 1.01,
MD5 `7c29d81c4fc05002527ffe7dc95b2ba0`. This project contains no ISO; please don't ask for one.

The European (ULES-00318) and Japanese (ULJM-05066) versions don't work: the mod is tied to
exact addresses in the USA version.

**On the website:** open the [patcher](https://mhf1x.vercel.app/patcher/), choose your ISO and save the result. Everything happens on your device;
nothing is uploaded.

![The patcher after a successful check](docs/site-patcher.jpg)

**xdelta:** or apply [`mhf1x.xdelta`](web/public/patch/mhf1x.xdelta) with any xdelta3 tool:

    xdelta3 -d -s your_game.iso mhf1x.xdelta MHF1X.iso

Then play the new ISO with your usual save.

- **Load the in-game save, not an old savestate.** A savestate contains the game's code, so
  one made without the mod turns the mod off.
- Tested on PPSSPP for Windows. PPSSPP on Android should work the same. A real PSP needs
  custom firmware, because the patched executable is not signed. Neither has been tested.

## Problems

| What happens | What to do |
|---|---|
| The patcher refuses the file | It says why: a compressed copy (CSO, CHD), another version, or an ISO that is already patched. It needs the original |
| The mod is not there | You loaded a savestate from before. Load your save in the game |
| The options are back to the start | They are in a file on the memory stick, beside your saves. Use the same PPSSPP folder |
| 60 FPS stutters | Switch it off in the System group. It is still a test |
| You want the original back | Play your original ISO. The save works in both |

## The website

![The website on a phone](docs/site-phone.jpg)

**Your hunter:** open the [hunter page](https://mhf1x.vercel.app/hunter/) and choose the folder `PSP/SAVEDATA` of your PPSSPP, or only `ULUS10084/MHPSP.BIN`.
The wishlist of the mod is `MHF1XWSH.BIN` in the same folder. The browser reads both and sends them nowhere. The kitchen page then
has your own cats. The save is
never changed.

It is made with Next.js. The game's data is in one SQLite file, `web/data/mhf1.db`, which `scripts/export_web.py` makes
from your own ISO together with the 3D models, pictures and music. None of that is in this repository. The script checks
the data before it replaces the old file: every link, every chance adding up to 100%, and the number of everything. You need Node.js 24 and Python 3.11 or newer.

    pip install pillow numpy imageio-ffmpeg
    python scripts/export_web.py your_game.iso
    cd web
    npm install
    npm run dev

For the finished site, set the address it will have. It needs a host that runs Node.js 24, not only one for files:

    SITE_URL=https://your.site npm run build
    npm start

In PowerShell: `$env:SITE_URL="https://your.site"; npm run build`. Search engines need the right address.

[mhf1x.vercel.app](https://mhf1x.vercel.app) updates by itself with every push to `main`. The game's data is not in the repository: the build
gets it from the site's private storage, in the version that `web/game-data.json` names. After making new data, upload it from `web/`
and commit that file:

    npm run save-game

On your own computer, `/control/` makes the data again from the ISO, shows the checks and lets you look into every table.
It is there with `npm run dev`, or with `CONTROL=1`, and never under a public address.

All texts of the site are in `web/src/locales/en/`, ready for more languages: [how to add one](web/src/locales/README.md).

## Build

You need Python 3.11 or newer and [armips](https://github.com/Kingcom/armips) 0.11.0, on the
PATH or in `tools/armips/`.

    python scripts/build_patch.py your_game.iso

It also needs the 19 event quests as `quests/60001.bin` to `60019.bin`, which are not in the repository.

This makes an ISO to play and an xdelta patch to share in `output/`, and updates the patch of the
website (`web/public/patch/`). Never share the ISO. The version number is in `VERSION`.

Default settings, positions and colour limits are set in `asm/config.asm`.

To see every movement, attack and dodge while you play, make a [debug build](CONTRIBUTING.md#debug-builds):
`python scripts/build_patch.py your_game.iso --debug`.

## Files

- `asm/`: the mod, in MIPS assembly.
- `scripts/build_patch.py`: assembles it and patches a copy of the ISO. `scripts/board.py` and `scripts/village_board.py`: the signs of
  the quest boards and the board of the village, made from your disc.
- `sos/`: the [service](sos/README.md) for SOS flares and quest boards.
- `mhx/`: [MHX Connect](mhx/README.md) for Windows and Android.
- `web/`: the website. `web/public/screens/`: the captures of the game on it and on this page.
- `scripts/export_web.py`: makes the website's data, models, pictures and music from your ISO. `scripts/site_db.py`: its
  database and the checks. `scripts/models.py` and `scripts/pictures.py`: the game's 3D models and pictures of them.
- `scripts/chest.py`: reads the item box of your house from your disc, for the Gathering Hall.
- `scripts/events.py`: the event quests' English texts.
- `scripts/export_data.py`: writes quests, rewards, drops, items, weapons with their upgrade paths, armor
  and skills from your ISO as JSON files to `dataset/`. They are game data, so they are not in the repository.
- `scripts/gamedata.py`: reads those tables. `scripts/drops.py`: where the quests are on the disc.
- `scripts/motions.py`: writes every movement of the hunter and the monsters, with its length, from your ISO to
  `output/motions/`. `scripts/read_log.py`: what the log of a debug build says.
- `scripts/materials.py`: where every item comes from, for the Materials screen.
- `scripts/weakness.py`: the damage each part of a monster takes, and its drawing, made from the models on your disc.
- `CHANGELOG.md`: what is new in every version, made from `web/src/locales/en/changelog-entries.json`.
- `SPEC.md`: the game's addresses and structures, and the known limits, with the changes of every version.

See [CONTRIBUTING.md](CONTRIBUTING.md) to help.

## Author and license

Made by [Alaa El-Daour](https://github.com/xalaad).

MIT for the mod's and the website's code, see [LICENSE](LICENSE). The game, its data, artwork and music belong to Capcom.
Not affiliated with or endorsed by Capcom. Monster Hunter is a
trademark of Capcom.
