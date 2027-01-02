# The guide

Everything MHF1X adds to Monster Hunter Freedom, and how to use it. [Back to the start](../README.md)

[SOS flares and quest boards](#sos-flares-and-quest-boards) · [In a hunt](#in-a-hunt) · [Drop list](#drop-list) · [Materials, wishlist and armor sets](#materials-wishlist-and-armor-sets) · [In town](#in-town) · [Controls and camera](#controls-and-camera) · [60 FPS](#60-fps) · [Faster loading](#faster-loading) · [Quests](#quests) · [Online](#online) · [MHX Connect](#mhx-connect) · [Bug fixes](#bug-fixes) · [Options](#options) · [Install](#install) · [Problems](#problems)

## SOS flares and quest boards

| | |
|---|---|
| ![SOS Flare Fired: hunters everywhere can see your call](../web/public/screens/live/sos-fired.webp) | ![A notice in the village: Aoratos needs help](../web/public/screens/live/sos-notice.webp) |
| **Fire a flare**: START, Fire SOS Flare | **Others see it** in every world, on every public server |
| ![The list of flares with the quest's paper](../web/public/screens/live/sos-list.webp) | ![A quest that two hunters are in, with its time left](../web/public/screens/live/joined.webp) |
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

![The quest board with a quest's paper](../web/public/screens/live/quest-board.webp)

**Joining a running hunt**: you start at the camp with the host's time left. Monsters are as hurt as they were. The last 10
minutes of a quest are closed.

**Lost the connection in a hunt?** The game asks whether to go back, and you return without leaving the map. If you say no,
the START menu has **Rejoin Hunt** for later.

**Change World**: the Felyne beside the hall's quest board shows who is in which world and hall, takes you there without
going back to the village, and changes your secret code.

![Change World: the worlds and their halls](../web/public/screens/live/change-world.webp)

What others can see: your hunter's name, the quest, the hall and the server. **Show my Quests** in the options hides your
quests from the boards, and a flare is always your own choice. How the service works, and what it keeps:
[sos/README.md](../sos/README.md).

## In a hunt

![A hunt against two Gravios, with their health at the bottom left](../web/public/screens/live/fight.webp)

| | |
|---|---|
| ![A hit on Yian Kut-Ku shows 68, and 12 for its element](../web/public/screens/live/damage.webp) | ![The panel with three monsters, their ailments and parts](../web/public/screens/live/ailments.webp) |
| Damage numbers: orange is the best hitzone, and the smaller number is the element | The panel staged with test monsters, to show ailments and every kind of icon |
| ![The quest time under the current money](../web/public/screens/live/time.webp) | ![The Controls group of 1.25: Input Buffer, Roll Protection, Hold to Gather, Fast Supplies and Longer Carving](../web/public/screens/live/play.webp) |
| The quest time, under your money | The options, with Hold to Gather. Since 1.26 it is in the Items group |

- **HP panel**: name, HP and bar of up to three large monsters in your area.
- **Status buildup**: poison, paralysis, sleep and tranquilizer, in percent.
- **Breakable parts**: an icon per part with the damage left until it breaks. Broken parts turn dark. For the tail,
  only cutting damage counts.
- **Damage numbers** on every hit, colored by how good the hitzone is, with separate numbers for elemental damage
  and status. Online, you see only your own.
- **Party ping**: signal bars and the ping in milliseconds before each name, in an online quest and in an online hall.
  It is measured between hunters who have the mod; for others it shows a dash. The green line under a name is the health.
- **Quest time**: how long the quest took, under your money on the screen with the reward.
- **Send to Item Box**: the second row on that screen opens your rewards, and X sends the chosen one to the box. Triangle
  sends all of them. What does not fit stays there.
- **Action ring**: stand where you can gather, mine, catch bugs, fish or carve, and its icon appears in the frame of the game's
  clock. The edge fills until you get the item. At the farm too.
- **Spots on the map**: gathering, mining, bugs and fishing, as long as there is something left. Without a Map in the pouch,
  only those near you.
- **Quick combine**: hold L to open the item bar and press R. The bar now shows what you can make from your pouch: choose
  with square and circle, and let go of L to combine. R once more goes back to your items. In towns too.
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

![The line in the blade gets shorter, here enlarged](../web/public/screens/live/sharpness.webp)

*The blade is enlarged in this picture.*

## Drop list

Press triangle on a quest at the counter, or open it from the START menu during a quest.

![An event quest at the counter with the Drops button](../web/public/screens/live/events.webp)

![All that a quest pays, with every chance](../web/public/screens/live/rewards.webp)

L and R change the tab. If the list on the left has more than 11 rows, square turns the page.

**Rewards** shows what the quest gives, for finishing it and for each broken part. The yellow line names the item you
always get; the chances are for the others. In a treasure hunt, each points row you reach pays out. Three village
quests also have a gift that the Village Chief gives once, when you talk to them afterwards:

![The gift of the Village Chief](../web/public/screens/live/chief-gift.webp)

![The points rows of a treasure hunt, on two pages](../web/public/screens/live/treasure-rewards.webp)

**Large drops** and **Small drops** show what carving gives, with the tail on its own.

![Drops of a large monster](../web/public/screens/live/carves.webp)

**Gathering** shows what each area of the map gives, how many places there are and how often each can be used.
Left and right go to the next area.

![Gathering places of an area](../web/public/screens/live/gathering.webp)

**Weakness** shows how much each part of a large monster takes from every kind of damage, and its best element. The
drawing is colored by the chosen kind; left and right change it. Square shows how well poison, paralysis and sleep
work, and whether the monster can be captured.

![Weakness of Crimson Fatalis](../web/public/screens/live/weakness.webp)

The 18 drawings, colored by cutting damage: grey takes little, white some, gold much, orange most.

![The drawings of all monsters](../web/public/screens/live/monsters.webp)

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
| ![What a piece needs, and where to get the chosen material](../web/public/screens/live/materials.webp) | ![The wishlist with all that is missing](../web/public/screens/live/wishlist.webp) |
| Materials: what is missing, and the best places for it | Wishlist: green once you have everything, and all that is missing in one list |

The Drop List option switches these screens too.

The website does the same, with your save if you like: [mix a set by skill](https://mhf1x.vercel.app/armor/) and
[keep a wishlist](https://mhf1x.vercel.app/hunter/) with the best quests for it.

## In town

- **Bigger boxes**: the item box and the equipment box have three pages instead of one, and each of the two books adds
  another, up to 500 places. A save still opens in the original game, which shows the first 300.
- **Combine in the item box**: a row of its own in the box's menu. It uses what is in the box, shows the chance, and makes
  one or all.
- **Item sets**: five sets for your pouch in the menu of the item box, to register and load.
- **Item box and kitchen where you need them**: the barrel at the fence beside the village elder, and the box of your
  house beside the shop in the Gathering Hall. At the hall's tables, circle asks whether to sit or to order a meal.

  | | |
  |---|---|
  | ![The barrel beside the elder is an item box](../web/public/screens/live/barrel.webp) | ![The item box and the farm box in the Gathering Hall](../web/public/screens/live/boxes.webp) |
  | The barrel beside the elder | The item box and the farm box in the hall |
  | ![A table in the Gathering Hall](../web/public/screens/live/table.webp) | ![Five item sets, with what is missing in red](../web/public/screens/live/sets.webp) |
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
- **Felyne Skills**: the three skills of each cat, colored by rarity, with their chances at level 1, 4 and 7. Shown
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
| ![The farm menu](../web/public/screens/live/farm.webp) | ![The report after Harvest All](../web/public/screens/live/report.webp) |
| The farm menu, before Harvest All | Its report: 63 items, and what the machines cost |
| ![The Meal Forecast in the kitchen](../web/public/screens/live/meal.webp) | ![The three skills of a cat](../web/public/screens/live/felyne.webp) |
| Meal Forecast: both foods, and each skill with its chance | Felyne Skills: colored by rarity, at level 1, 4 and 7 |

![The status page: attack 888, and 185 in brackets](../web/public/screens/live/attack.webp)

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

**Triangle and circle**: every quick tap counts, and the attack starts after 67 ms each time. The original takes 67 or 100 ms, and
forgets about one in three very quick taps. Both buttons together work as before. This needs no setting.

**Camera**: as in the original until you change it.

- **Camera Distance**: Close, Normal, Far and Farther, up to half as far again. Walls still bring it closer.
- **View Angle**: 50, 58 or 65 degrees.
- **Camera Height** when a quest starts, and **Turn Speed** in four steps.
- **Map Size** in the Display group: Normal, Medium or Small.

![The Camera group of the options](../web/public/screens/live/options-camera.webp)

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

![The System group with 60 FPS on](../web/public/screens/live/fps.webp)

## Faster loading

The original reads its files one small piece a frame. Now it reads them without the waits, in towns, in quests and between areas.
There is nothing to set. In the Gathering Hall, the connection to the others still takes its own time.

## Quests

- **Treasure hunts offline**: Treshi in the Gathering Hall offers all five without a connection too, once your story
  has reached them.

  ![A treasure hunt at Treshi, without a connection](../web/public/screens/live/treasure.webp)

- **Event quests**: the 19 quests the Japanese version offered as downloads, on the Gathering Hall's quest list, with
  new English texts.

## Online

| | |
|---|---|
| ![The servers that answer, with their hunters in each world](../web/public/screens/live/servers.webp) | ![The halls of a server](../web/public/screens/live/halls.webp) |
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

| ![Swipe to a game and press Play](../web/public/screens/mhx-phone-play.jpg) | ![SOS flares and running hunts](../web/public/screens/mhx-phone-sos.jpg) | ![The halls of a server](../web/public/screens/mhx-phone-halls.jpg) | ![The phone as the server](../web/public/screens/mhx-phone-server.jpg) |
|---|---|---|---|
| **Play**: swipe to your game | **SOS**: who needs help now | **Online**: who is in which hall | **Nearby**: your phone as the server |

1. Open `MHX.apk`. Android asks once if your browser may install apps, and Play Protect may warn, because it is not from
   a store.
2. Open PPSSPP's folder and the one with your games. PPSSPP has to keep its files in a folder you chose: its private one
   is closed to other apps. You can change that in PPSSPP under Settings, System.
3. Enter your name, choose a server and press **Play**. If name or server are new, MHX asks you to close PPSSPP first,
   because PPSSPP reads its settings only when it starts.

**The mod, without a PC**: with the game (USA) in one of your folders, the original or one with MHF1X, choose Freedom and press
**Get MHF1X**. MHX loads the newest patch from the website, makes the new game beside it or in another open
folder, and checks every part of it. **Settings** shows every option of the mod, to choose before it is made. It needs 750 MB. When a new version is out, the same place says **Update to**,
with the newest one **Patch it again**. The round arrow beside it looks for a new patch and a new MHX at once.

**SOS**: all flares and quests to join, live. **Join** sets the server and starts your game. Switch on **Tell me about new flares**
to get a message, also while MHX is closed. To fire a flare yourself, use the game: START, Fire SOS Flare.

<img src="../web/public/screens/mhx-phone-patch.jpg" width="300" alt="Before a game is made: from the original to the new file, and what happens to the old version">

**The files of a game**: the line with its version, under the picture, opens them. Choose which one you play, delete a
version with the mod, or press **Patch it again** if a file is damaged. An old version goes only when the new one has passed
every check, and MHX never deletes an original.

**Your phone as the server**: switch it on under Nearby, in a Wi-Fi or on the phone's own hotspot. It goes on while you
play, with a line among your notifications. Others with MHX find it by themselves; without it, they enter the address it
shows in PPSSPP. How it is built: [mhx/android](../mhx/android/README.md).

### On Windows

![MHX: the four games, the hunter, the server and Play](../web/public/screens/mhx.png)

![SOS flares and hunts to join](../web/public/screens/mhx-sos.png)

1. Close PPSSPP and start MHX. It finds PPSSPP and your ISOs. If one is missing, choose **Add an ISO**.
2. Choose one of the four games, your hunter's name and a server. If you have several ISOs of a game, pick one under
   **Version**: the newest mod is on top, your original at the end.
3. Press **Play**. MHX saves the name and the server in PPSSPP and starts the game.

No MHF1X yet, or an older one? Press **Get MHF1X** beside the picture of the game: MHX makes it from your original ISO, or from the
game you have. **Settings**, **Change** shows every option of the mod, to choose before it is made.
With the newest one there, the same button says **Patch it again**, and the one beside it looks for a new patch and a new MHX. **Delete** removes a version with the mod, never an
original.

| | |
|---|---|
| ![All servers with ping, hunters and halls](../web/public/screens/mhx-online.png) | ![The server of the PC on each of its networks](../web/public/screens/mhx-local.png) |
| **Online**: who is on which server and in which hall | **Local network**: your PC as the server |
| ![A new server is checked](../web/public/screens/mhx-add.png) | ![Who came and left](../web/public/screens/mhx-activity.png) |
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
[mhx/windows](../mhx/windows/README.md).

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

START, **MHF1X Options**, the same in towns and in quests, and on the title screen under Options, above Sound. L and R change the group, X or left and right change a setting, and
square puts it back to its default. An orange mark shows what you have changed. Your choices are kept.

![MHF1X Options in the START menu](../web/public/screens/live/menu.webp)

![MHF1X Options](../web/public/screens/live/options.webp)

| Group | Option | Default |
|---|---|---|
| Monster | Monster HP, Ailments, Breakable parts, Damage numbers, Ailment numbers | On |
| Monster | Panel background: Off, Low, Mid, High | Mid |
| Display | Map Spots, Sharpness Bar, Quest Time, True Attack | On |
| Display | Map Size: Normal, Medium, Small | Normal |
| Display | Status Display, Map Display | the game's own options |
| Camera | Camera Distance: Close, Normal, Far, Farther | Normal |
| Camera | View Angle: Normal, Wide, Wider | Normal |
| Camera | Camera Height: Low, Normal, High | Normal |
| Camera | Turn Speed: Slow, Normal, Fast, Faster | Normal |
| Camera | Camera Type, Camera Direction | the game's own options |
| Controls | Input Buffer: Off, Short, Normal, Long | Normal |
| Controls | Roll Protection: Normal, Longer, Long, Auto | Auto |
| Controls | Targeting | the game's own option |
| Items | Quick Combine: One or All | One |
| Items | Action Ring, Hold to Gather, Fast Supplies, Longer Carving | On |
| Online | Gathering Hall: Manual shows the online screen, Auto lets the game pick a hall | Manual |
| Online | Show my Quests, SOS Notices, Party Ping | On |
| Town | Item Box and Kitchen, Item Sets, Farm Menu, Meal Forecast, Felyne Skills, Treasure Hunts | On |
| System | 60 FPS (test) | Off |
| System | Drop List, PS2 Bonuses | On |
| System | Confirm Button: X, or O as in the Japanese version | X |

## Install

You need your own copy of the game as an ISO: ULUS-10084, version 1.01,
MD5 `7c29d81c4fc05002527ffe7dc95b2ba0`. This project contains no ISO; please don't ask for one.

The European (ULES-00318) and Japanese (ULJM-05066) versions don't work: the mod is tied to
exact addresses in the USA version.

**A save from the European or Japanese version:** the [save converter](https://mhf1x.vercel.app/save-converter/) takes it over to the USA version, or from
any version to any other. It runs in your browser. Keep your old save: it is not yet tried in a European or Japanese game.

**On the website:** open the [patcher](https://mhf1x.vercel.app/patcher/), choose your ISO, the original or one that has
MHF1X already, change the settings if you like, and save the result. Everything happens on your device;
nothing is uploaded.

**xdelta:** or apply [`mhf1x.xdelta`](../web/public/patch/mhf1x.xdelta) with any xdelta3 tool:

    xdelta3 -d -s your_game.iso mhf1x.xdelta MHF1X.iso

Then play the new ISO with your usual save.

- **Load the in-game save, not an old savestate.** A savestate contains the game's code, so
  one made without the mod turns the mod off, and one from an older version can crash the game. Since 1.26.1
  each version has its own savestates in PPSSPP, so old ones are no longer offered.
- Tested on PPSSPP for Windows. PPSSPP on Android should work the same. A real PSP needs
  custom firmware, because the patched executable is not signed. Neither has been tested.

## Problems

| What happens | What to do |
|---|---|
| The patcher refuses the file | It says why: a compressed copy (CSO, CHD), another version, or an ISO that is already patched. It needs the original |
| The mod is not there | You loaded a savestate from before. Load your save in the game |
| The game crashes after an update, often at the Gathering Hall | You loaded a savestate from an older version. Start the game and load your save in the game |
| The options are back to the start | They are in a file on the memory stick, beside your saves. Use the same PPSSPP folder |
| 60 FPS stutters | Switch it off in the System group. It is still a test |
| You want the original back | Play your original ISO. The save works in both |
