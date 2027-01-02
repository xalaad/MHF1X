# Changelog

Every version of [MHF1X](https://mhf1x.vercel.app), newest first. With filters and a search: [mhf1x.vercel.app/changelog](https://mhf1x.vercel.app/changelog/).

[Patch your game](https://mhf1x.vercel.app/patcher/) · [Releases](https://github.com/xalaad/MHF1X/releases) · [What comes next](docs/ROADMAP.md) · [Technical notes](docs/SPEC.md) · [Feed](https://mhf1x.vercel.app/changelog/feed.xml)

## [1.26.2](https://github.com/xalaad/MHF1X/releases/tag/v1.26.2): Quicker buttons

January 2, 2027

**Better**

- Triangle and circle start their attack after 67 ms every time, and every quick tap counts. The original takes 67 or 100 ms, and loses about one in three very quick taps.
- Input Buffer: a press that was remembered comes without waiting once more. [Input buffer](https://mhf1x.vercel.app/features/#input-buffer)

## [1.26.1](https://github.com/xalaad/MHF1X/releases/tag/v1.26.1): Hunting together without crashes

January 2, 2027

**New**

- Send to Item Box: a second row on the reward screen of every quest, alone and online. X sends the chosen item, triangle sends all of them. What does not fit stays there.
- Rejoin: who loses the connection in a hunt is asked, and goes back into it without leaving the map. Later the START menu has it too: Rejoin Hunt.
- Combine in the item box: a row of its own in the box's menu. It uses what is in the box, shows the chance, and makes one or all.
- MHF1X Options on the title screen, under Options: the same screen as in the game, before you load a save.
- Choose the settings before you patch: the website and MHX show every option of the mod. Leave them, and what you have set in the game stays.
- Confirm Button: O to confirm and X to go back, as in the Japanese version. In the options, under System.
- Map spots show what to do there, and turn gray when they are empty.

**Better**

- News in the hall and in quests, such as a posted quest, a flare or who joined, comes as one small message in the middle of the screen, and every pop-up has the same border.
- The quest board names the host and shows each quest once, also those of players with the original game until they depart.
- Change World counts the hunters while it is open, and counts your own hall too.
- Small monsters follow the same hunter's game for everybody, without jumping, also while somebody joins or leaves.
- To update, patch the game you have: the website and MHX now take the original or any game with MHF1X from 1.19.0 on. The result is the same.
- Quick Combine shows what can be made, and a cross over what you have no tool for.
- The options show with a scroll bar that there is more, and the hall says who departed on a quest.

**Fixed**

- The same quest of the same hunter could stand on the board twice after departing.
- Changing weapon or armor at the hall's item box could freeze the game for everybody in the hall.
- Who left a hall and came back could stay invisible to the others. Everybody needs this version for it.
- Joining a running hunt after somebody had left it, fainting, and changing the area while somebody joins: nobody is stuck any more, and the camera stays with its hunter.
- "You Entered the Hunt!" is said once, not twice.
- A savestate from an older version could crash the game, for example on the way into the Gathering Hall. Each version now has its own savestates in PPSSPP, so an old one is no longer offered. Your save is not touched: load it in the game.

## [1.26.0](https://github.com/xalaad/MHF1X/releases/tag/v1.26.0): Action ring, spots on the map, and quick combine

January 1, 2027

**New**

- Action Ring: stand where you can gather, mine, catch bugs, fish or carve, and the icon shows it in the frame of the game's own clock. Its edge fills until you get the item. In quests and at the farm. [Action ring](https://mhf1x.vercel.app/features/#action-ring)
- Map Spots: gathering, mining, bugs and fishing on the quest's map, as long as there is something left. [Spots on the map](https://mhf1x.vercel.app/features/#map-spots)
- Quick Combine: hold L and press R, and the item bar shows what you can make from your pouch. Let go of L to combine. [Quick combine](https://mhf1x.vercel.app/features/#quick-combine)
- Save converter: take your hunter from any version of the game to any other, USA, Europe and Japan, in your browser. [Save converter](https://mhf1x.vercel.app/save-converter/)

**Better**

- The options have a group Items, and their lists scroll. [One options screen](https://mhf1x.vercel.app/features/#one-options-screen)
- SOS Flares in the START menu is grey in a quest that is not online, instead of an empty row.

## [1.25.1](https://github.com/xalaad/MHF1X/releases/tag/v1.25.1): Quest Time in its place, and a list of everything to test

January 1, 2027

**New**

- Testing: everything the mod does as a list to play through, with what passed, when and with which version. Your own ticks stay on your device. [Testing](https://mhf1x.vercel.app/testing/)
- What comes next: the plan with its months, and a place for your ideas. [What comes next](https://mhf1x.vercel.app/roadmap/)
- MHX 1.5 says when a newer MHX is out. Both apps look for it and for a new patch when they open, and again when you ask. [MHX Connect](https://mhf1x.vercel.app/mhx/)

**Better**

- Quest Time is under your money on the screen with the reward, in the same style, and no longer on the one with the guild points. [Quest time](https://mhf1x.vercel.app/features/#quest-time)
- This site: real pictures of the game at the top, and a smaller menu, the same on PC and phone. Gear holds the weapons, the armor and the items. [Weapons](https://mhf1x.vercel.app/weapons/)

**Fixed**

- Quest Time showed nearly the whole limit after a quest that ended early, like a gathering quest: the countdown to the way home was counted too.

## [1.25.0](https://github.com/xalaad/MHF1X/releases/tag/v1.25.0): SOS flares, and quest boards for every world

January 1, 2027

**New**

- SOS Flares: call for help from the START menu, in the hall or in the middle of a hunt. Hunters in every world and on every public server see it in the game, on this site and in MHX, and one button brings them to you. [SOS Flares](https://mhf1x.vercel.app/features/#sos-flares)
- Join a running hunt: helpers start at the camp with the host's time left, and the monsters as hurt as they are. Closed in the last 10 minutes. [Join a running hunt](https://mhf1x.vercel.app/features/#join-mid-hunt)
- Quest boards beside the village elder and in the Gathering Hall: every open quest of your server, with its paper, drops, hunters and time left. X takes you to its hall and into the quest. [Quest boards](https://mhf1x.vercel.app/features/#quest-board)
- Change World: the Felyne beside the hall's quest board shows who is in which world and hall, and takes you there without going back to the village. [Change World](https://mhf1x.vercel.app/features/#change-world)
- Private worlds on the board: with the same code you and your friends see each other's quests and can join them mid-hunt. Quests with a password are marked, and X asks for it.
- Input Buffer: an attack or roll pressed a little too early comes as soon as it can, instead of being lost. Off, 0.20, 0.33 or 0.50 seconds. [Input buffer](https://mhf1x.vercel.app/features/#input-buffer)
- Camera Distance and Turn Speed, each in four steps. [Camera](https://mhf1x.vercel.app/features/#camera-and-map)
- Pop-ups say what has become of your flare, your quest and your party: posted, fired, joined, left, complete.
- MHX 1.4: a page for SOS flares and quests, with a message when somebody needs help. [Get MHX Connect](https://mhf1x.vercel.app/mhx/)
- The site shows SOS flares and running hunts live. [Flares burning now](https://mhf1x.vercel.app/sos/)

**Better**

- Faster loading: the next area in about 1 second instead of 4, the start of a quest in 2 instead of 5. Measured in PPSSPP on one PC. [Faster loading](https://mhf1x.vercel.app/features/#faster-loading)
- The options are in seven groups: Monster, Display, Camera, Controls, Online, Town and System. Square sets a default, and a mark shows what you have changed. Your settings are kept. [One options screen](https://mhf1x.vercel.app/features/#one-options-screen)
- The START menu shows eight rows a page, with SOS Flares and the wishlist within reach.
- MHX always offers to patch your game again, and a button looks for a new patch at once.
- Flares, quests and halls can be refreshed on the site and in MHX.

**Fixed**

- A quick second press of a button was lost.
- In an online hall, hunters could be invisible to each other, or a hunter seemed to be alone.
- The original game could crash at the edge of a map.

## [1.24.0](https://github.com/xalaad/MHF1X/releases/tag/v1.24.0): Small monsters are the same for everybody

December 31, 2026

**New**

- Online, small monsters such as Aptonoth and Velociprey are now in the same place for every hunter, do the same, and die in the same place. In the original game each player sees their own.

**Better**

- It works between hunters who have this version, so everybody should update. With anybody else, small monsters stay as in the original.

## [1.23.0](https://github.com/xalaad/MHF1X/releases/tag/v1.23.0): See the ping of every hunter, and steadier online play

December 31, 2026

**New**

- Signal bars and the ping before each name, in online halls and quests. It is measured between hunters who have the mod, and hidden while you are alone. [Party ping](https://mhf1x.vercel.app/features/#party-health)
- MHX 1.3: its server now also carries the hunts, so devices that cannot reach each other directly can play together. Update MHX on every device, and choose the server again. [Get MHX Connect](https://mhf1x.vercel.app/mhx/)

**Better**

- Hunters walk smoothly in the online hall: a circle looks like a circle to the others too. Everybody needs the new version for it.

**Fixed**

- On a server run by MHX 1.3, halls no longer show hunters who are gone. That could keep two people in the same hall from seeing each other.

## [1.22.1](https://github.com/xalaad/MHF1X/releases/tag/v1.22.1): 60 FPS without flicker, and MHX patches your game

December 31, 2026

**New**

- MHX makes the modded game itself, on the phone and on the PC: one button takes your original ISO and the newest patch, and later updates it. [Get MHX Connect](https://mhf1x.vercel.app/mhx/)
- MHX for Windows can open its own Wi-Fi, so that phones can join a PC on a cable or without any network. It also says when the firewall keeps guests out, and can let them in.
- MHX 1.2 on the phone and the PC: patch the game again, choose where it goes, and delete old versions. Your original is never touched, and an old game goes only when the new one has passed every check. [Get MHX Connect](https://mhf1x.vercel.app/mhx/)

**Better**

- MHX always shows the title picture of the game, and has a new page about itself with clearer links.
- MHX 1.2 on the phone: Play and the server have their own place below the page and cover nothing, panels follow your finger, and swiping, tabs and the making of a game are animated.

**Fixed**

- With 60 FPS, bodies and arms flickered while running in town, when other people came into view. [60 FPS (test)](https://mhf1x.vercel.app/features/#60-fps-test)
- With 60 FPS, the lines of a menu flickered when going up and down.
- The opening movie flickered with 60 FPS. It now starts when your hunter is loaded, and movies stay as they are.

## [1.22.0](https://github.com/xalaad/MHF1X/releases/tag/v1.22.0): 60 FPS for everything that moves

December 31, 2026

**New**

- Roll Protection: how long a roll or hop keeps you safe, 0.20, 0.27 or 0.33 seconds. Auto keeps the original 0.20 at 30 FPS and gives you 0.33 with 60 FPS. [Roll protection](https://mhf1x.vercel.app/features/#roll-protection)
- 3 MB more memory for the mod, so that bigger things fit in from now on. Your old saves work as before.
- For developers: a debug build with a table and a log of every movement, attack and dodge, a button delay meter, and a script that exports all movements from your own ISO. None of it is in the released game.

**Better**

- 60 FPS is made anew: monsters, hunters, the camera, menus and numbers all move in the pictures in between, also in fast turns. It is still a test and off at first: turn it on in the View tab. [60 FPS (test)](https://mhf1x.vercel.app/features/#60-fps-test)

## [1.21.6](https://github.com/xalaad/MHF1X/releases/tag/v1.21.6): Armor sets with the needed pieces only

December 31, 2026

**New**

- Each needed piece can be changed for any other one that fits. What you have, or can get first, comes first.

**Better**

- The search for armor sets shows every way to get your skills, and only the pieces that are needed for them. The other places say Any, so you can wear what you like there. [Armor set search](https://mhf1x.vercel.app/features/#armor-set-search)
- This site's search by skill works the same way, with a limit for rarity, and leaves the free places empty. [Armor](https://mhf1x.vercel.app/armor/)

**Fixed**

- The search offered armor up to rarity 8. The rarest armor in this game is rarity 7.
- Long lines in Materials were cut off, like the name of Yian Kut-Ku. They now move to their end and back. [Materials at the smith](https://mhf1x.vercel.app/features/#materials-at-the-smith)
- The Wishlist button in the START menu of quests no longer covers the help text.
- The online screen showed a much too long time for the first server, because it counted the opening of the screen too.

## [1.21.5](https://github.com/xalaad/MHF1X/releases/tag/v1.21.5): One screen to play online, and MHX Connect

December 31, 2026

**New**

- Going online opens one screen: first the servers that answer, with their connection and hunters, then the halls of the one you choose, with everybody's name. [Gathering Hall](https://mhf1x.vercel.app/gathering-hall/)
- Five worlds of ten halls: Public for everybody, Low Rank, High Rank and Events for players with MHF1X, and Private for friends with your five-letter code.
- To play on another server, a card shows the address to enter in PPSSPP and joins by itself when you come back.
- A search for a server in your own Wi-Fi, and help that checks your connection, with steps for playing online, in one Wi-Fi or without internet.
- MHX Connect, a free app for Android and Windows, plays every Monster Hunter of the PSP together: it shows who is in which hall, sets your name and server in PPSSPP and starts the game. The phone needs no PC. [Get MHX Connect](https://mhf1x.vercel.app/mhx/)
- Your phone or PC can be the server for the hunters around you, in a Wi-Fi, on a hotspot or by cable, without the internet. Others with MHX find it by themselves. [Your phone as the server](https://mhf1x.vercel.app/features/#your-phone-as-the-server)
- This site shows who is online now, in every hall of the public servers. You can add a server of your own. [Gathering Hall](https://mhf1x.vercel.app/gathering-hall/)
- Every item on this site says what it does in numbers: healing, bomb and knife damage, traps, whetstones and charms, with the game's own icon. [Items](https://mhf1x.vercel.app/items/)
- This site's kitchen explains all 28 Felyne skills: what each does, how rare it is in its own color, and the best chance a cat can give. [Felyne skills](https://mhf1x.vercel.app/kitchen/)
- Rarity on the armor page: its color is the light behind every set and piece, with a filter, sorting, resistances and from when on the materials can be had. [Armor](https://mhf1x.vercel.app/armor/)

**Better**

- On this site's armor page the materials of a piece open in the list itself and close again, and items open in a narrow panel beside the page. [Armor](https://mhf1x.vercel.app/armor/)
- The home page shows all features by kind, with new, whole pictures from the game and the app that open bigger, and the next one by itself. [Home](https://mhf1x.vercel.app/)
- The patcher leads through three clear steps, and the last one says how to play: alone, online, or in one room without the internet. [Patcher](https://mhf1x.vercel.app/patcher/)
- The smith's three screens have a chapter of their own under Features: materials, wishlist and the search for sets by skill. [The smith in a quest](https://mhf1x.vercel.app/features/#the-smith-in-a-quest)

**Fixed**

- Items that no shop sells no longer show a price, and supply items no longer show a sale. [Items](https://mhf1x.vercel.app/items/)

## [1.20.2](https://github.com/xalaad/MHF1X/releases/tag/v1.20.2): Every button press counts

December 30, 2026

**New**

- Triangle shows the materials in the shop for ready-made weapons and armor too. [Materials at the smith](https://mhf1x.vercel.app/features/#materials-at-the-smith)

**Better**

- The Materials hint is in the card of the piece, beside the amount, and only where triangle works.

**Fixed**

- Triangle on the smith's list opened the materials without showing them, and that invisible screen took every button until you pressed circle. It shows at once now. [Materials at the smith](https://mhf1x.vercel.app/features/#materials-at-the-smith)
- From the second page of the smith's list on, triangle could be refused without a reason. [Materials at the smith](https://mhf1x.vercel.app/features/#materials-at-the-smith)
- Very short taps and quick double presses are no longer lost between two frames, in menus and in hunts. [Buttons that count](https://mhf1x.vercel.app/features/#buttons-that-count)

## [1.20.1](https://mhf1x.vercel.app/changelog/#v1-20-1): Only sets you can really make

December 30, 2026

**New**

- This site mixes pieces of all sets for up to three skills, by where their materials come from, and shows which piece brings which points. [Mix by skill](https://mhf1x.vercel.app/armor/)

**Fixed**

- The armor set search no longer suggests the 11 pieces that no smith makes, like Expert Piercing, unless you already have them. [Try the search](https://mhf1x.vercel.app/armor/)

## [1.20.0](https://github.com/xalaad/MHF1X/commit/2cc8159): 60 FPS

December 29, 2026

**New**

- 60 FPS: one more picture between every two of the game's, while speed, hits and timers stay as they are. A test, and off until you turn it on. [60 FPS (test)](https://mhf1x.vercel.app/features/#60-fps-test)
- This website: monsters in 3D, quests, weapons, armor, items and the kitchen, with a wishlist that adds up materials and finds the best quests for them. It reads your save, also the wishlist you made in the game. [Your hunter](https://mhf1x.vercel.app/hunter/)

**Better**

- A View tab in the options, for 60 FPS, the camera and the size of the map. [Camera and map](https://mhf1x.vercel.app/features/#camera-and-map)

## [1.19.0](https://mhf1x.vercel.app/changelog/#v1-19-0): Materials, wishlist and armor sets

December 29, 2026

**New**

- Materials: press triangle at the smith to see what a piece needs, what you have, and where to get the rest. [Materials at the smith](https://mhf1x.vercel.app/features/#materials-at-the-smith)
- A wishlist for up to 10 pieces that adds up everything that is missing. [Wishlist](https://mhf1x.vercel.app/features/#wishlist)
- A search for armor sets with up to three skills. [Armor set search](https://mhf1x.vercel.app/features/#armor-set-search)
- All three are in the START menu of quests too, with square.

## [1.18.0](https://mhf1x.vercel.app/changelog/#v1-18-0): Less waiting, a wider view

December 29, 2026

**New**

- Hold to Gather and Fast Supplies: one button, held. [Hold to gather](https://mhf1x.vercel.app/features/#hold-to-gather)
- 75 seconds instead of 60 to carve Lao-Shan Lung and Fatalis when you hunt alone. [Longer carving](https://mhf1x.vercel.app/features/#longer-carving)
- View Angle, Camera Height and Map Size. [Camera and map](https://mhf1x.vercel.app/features/#camera-and-map)
- True Attack: the number the game calculates with, behind the one it shows. [True attack](https://mhf1x.vercel.app/features/#true-attack)
- PS2 Bonuses, without the PS2. [PS2 bonuses](https://mhf1x.vercel.app/features/#ps2-bonuses)
- A second farm box, in the Gathering Hall. [Farm menu](https://mhf1x.vercel.app/features/#farm-menu)

## [1.17.1](https://mhf1x.vercel.app/changelog/#v1-17-1): Farm crash

December 29, 2026

**Fixed**

- The farm's menu crashed the game after the drop list had been opened. [Farm menu](https://mhf1x.vercel.app/features/#farm-menu)

## [1.17.0](https://mhf1x.vercel.app/changelog/#v1-17-0): The whole farm in one menu

December 29, 2026

**New**

- The farm's box opens a menu: harvest all, plant and fertilize three fields, and switch each machine. [Try the farm menu](https://mhf1x.vercel.app/farm/)

## [1.16.0](https://mhf1x.vercel.app/changelog/#v1-16-0): One-press harvest

December 29, 2026

**New**

- An item box at the entrance of Kokoto Farm collects everything at once. [Farm](https://mhf1x.vercel.app/farm/)

## [1.15.2](https://mhf1x.vercel.app/changelog/#v1-15-2): Gifts of the Village Chief

December 29, 2026

**Better**

- The drop list shows the Village Chief's gift for the three quests that have one. [Quest rewards](https://mhf1x.vercel.app/features/#quest-rewards)

## [1.15.1](https://mhf1x.vercel.app/changelog/#v1-15-1): Certain rewards

December 29, 2026

**Better**

- The drop list names the first reward that a quest always gives, and what each points row of a treasure hunt pays. [Quest rewards](https://mhf1x.vercel.app/features/#quest-rewards)

## [1.15.0](https://mhf1x.vercel.app/changelog/#v1-15-0): Up to 500 places in each box

December 29, 2026

**New**

- Item box and equipment box have three pages, and one more with each of the two books. [Bigger boxes](https://mhf1x.vercel.app/features/#bigger-boxes)
- Treasure hunts offline. [Treasure hunts alone](https://mhf1x.vercel.app/features/#treasure-hunts-alone)

**Better**

- Long drop lists have pages.

## [1.14.1](https://mhf1x.vercel.app/changelog/#v1-14-1): More room

December 29, 2026

**Better**

- More room around the text of Item Sets and under the Weakness table.

## [1.14.0](https://mhf1x.vercel.app/changelog/#v1-14-0): Better drawings of weaknesses

December 29, 2026

**New**

- Square shows how poison, paralysis and sleep work on it. [Monsters](https://mhf1x.vercel.app/monsters/)

**Better**

- The Weakness tab draws every monster in shaded shapes, with part names in the color of the drawing. [Weakness](https://mhf1x.vercel.app/features/#weakness)

## [1.13.0](https://mhf1x.vercel.app/changelog/#v1-13-0): Gathering and weaknesses

December 29, 2026

**New**

- Gathering tab: what each area of the map gives. [Gathering](https://mhf1x.vercel.app/features/#gathering)
- Weakness tab: how much each part takes, on a drawing of the monster. [Weakness](https://mhf1x.vercel.app/features/#weakness)

## [1.12.1](https://mhf1x.vercel.app/changelog/#v1-12-1): Hint at the counter

December 29, 2026

**Better**

- The Drops hint is at the bottom of the quest's paper, no longer on the money.

## [1.12.0](https://mhf1x.vercel.app/changelog/#v1-12-0): Drop list

December 29, 2026

**New**

- Every reward and carve with its chance, at the quest counter and during quests. [Quest rewards](https://mhf1x.vercel.app/features/#quest-rewards)

**Better**

- The Time Ring of 1.10.0 is gone again.

## [1.11.1](https://mhf1x.vercel.app/changelog/#v1-11-1): Tidier item box

December 29, 2026

**Fixed**

- The strip under the item box menu covered Item Sets.

## [1.11.0](https://mhf1x.vercel.app/changelog/#v1-11-0): Item sets and quest time

December 29, 2026

**New**

- Five sets for your pouch. [Item sets](https://mhf1x.vercel.app/features/#item-sets)
- The time a quest took, at its end. [Quest time](https://mhf1x.vercel.app/features/#quest-time)

**Better**

- Sharpness is a line in the blade. [Sharpness bar](https://mhf1x.vercel.app/features/#sharpness-bar)

## [1.10.0](https://mhf1x.vercel.app/changelog/#v1-10-0): Hunt tab

December 29, 2026

**New**

- The health of your party in online quests. [Party health](https://mhf1x.vercel.app/features/#party-health)
- Sharpness Bar and Time Ring. [Sharpness bar](https://mhf1x.vercel.app/features/#sharpness-bar)

## [1.9.1](https://mhf1x.vercel.app/changelog/#v1-9-1): Room to grow

December 29, 2026

**Better**

- Nothing new to see: the mod's memory is one block now, with room for what came after.

## [1.9.0](https://mhf1x.vercel.app/changelog/#v1-9-0): See who is in the hall

December 29, 2026

**New**

- Other hunters are drawn in an online hall before a quest starts. [See the others](https://mhf1x.vercel.app/features/#see-the-others)

**Better**

- The list of halls names the players, and calls the halls Gathering Hall A to J. [Gathering Hall](https://mhf1x.vercel.app/gathering-hall/)

## [1.8.1](https://mhf1x.vercel.app/changelog/#v1-8-1): Easier list of halls

**Better**

- Empty halls are grey, and the cursor starts on the first hall with hunters. [Try the list](https://mhf1x.vercel.app/gathering-hall/)

**Fixed**

- New equipment also reaches players who are not in your quest yet.

## [1.8.0](https://mhf1x.vercel.app/changelog/#v1-8-0): List of online halls

**New**

- All ten halls with the number of hunters in each. Triangle searches again. [List of halls](https://mhf1x.vercel.app/features/#list-of-halls)

## [1.7.2](https://mhf1x.vercel.app/changelog/#v1-7-2): Boxes that fit in

**Better**

- The village's item box is one of its barrels, and the hall has the box of your house. [Boxes nearby](https://mhf1x.vercel.app/features/#boxes-nearby)

**Fixed**

- Titles and chest trembled when the camera moved.

## [1.7.1](https://mhf1x.vercel.app/changelog/#v1-7-1): Order at the table

**Better**

- Circle at a table of the hall asks whether to sit or to eat. [Meals in the hall](https://mhf1x.vercel.app/features/#meals-in-the-hall)

**Fixed**

- Names flickered, and showed for places behind the camera.

## [1.7.0](https://mhf1x.vercel.app/changelog/#v1-7-0): Boxes and kitchen where you need them

**New**

- An item box beside the village elder, and an item box and kitchen in the Gathering Hall. [Boxes nearby](https://mhf1x.vercel.app/features/#boxes-nearby)
- Others in an online hall see your new equipment and your meal.

## [1.6.0](https://mhf1x.vercel.app/changelog/#v1-6-0): Felyne skills

**New**

- The three skills of a cat with their chances, before you hire it. [All skills](https://mhf1x.vercel.app/kitchen/)

## [1.5.0](https://mhf1x.vercel.app/changelog/#v1-5-0): Meal forecast

**New**

- What two foods do together, before you eat. [Try the kitchen](https://mhf1x.vercel.app/kitchen/)

## [1.4.1](https://mhf1x.vercel.app/changelog/#v1-4-1): Button pictures

**Fixed**

- The options showed codes instead of button pictures.

## [1.4.0](https://mhf1x.vercel.app/changelog/#v1-4-0): Now called MHF1X

**Better**

- One larger options screen, the same in towns and quests. [One options screen](https://mhf1x.vercel.app/features/#one-options-screen)

**Fixed**

- Triangle and circle were ignored when tapped for exactly two frames. [Buttons that count](https://mhf1x.vercel.app/features/#buttons-that-count)
- Yian Garuga arrived dead in its two quests. [Yian Garuga](https://mhf1x.vercel.app/features/#yian-garuga)
- Friendship stopped growing after a move to another PSP. [Friendship](https://mhf1x.vercel.app/features/#friendship)

## [1.3.0](https://mhf1x.vercel.app/changelog/#v1-3-0): Options in the game's own menu

**Better**

- The mod's settings moved into the Options screens, in towns too. [One options screen](https://mhf1x.vercel.app/features/#one-options-screen)

## [1.2.0](https://mhf1x.vercel.app/changelog/#v1-2-0): Event quests and settings

**New**

- All 19 event quests of the Japanese version, in English. [Event quests](https://mhf1x.vercel.app/features/#event-quests)
- Settings in the START menu, saved on the memory stick.

**Better**

- Separate icons for the left and the right wing. [Breakable parts](https://mhf1x.vercel.app/features/#breakable-parts)

## [1.1.0](https://mhf1x.vercel.app/changelog/#v1-1-0): Parts that are really broken

**Better**

- A part goes dark when the game has really broken it, and a dark plate is behind the panel. [Breakable parts](https://mhf1x.vercel.app/features/#breakable-parts)

## [1.0.0](https://mhf1x.vercel.app/changelog/#v1-0-0): The first version

**New**

- Monster health and ailments. [Monster health](https://mhf1x.vercel.app/features/#monster-health)
- Breakable parts and damage numbers. [Damage numbers](https://mhf1x.vercel.app/features/#damage-numbers)
- A patcher in the browser. [Patcher](https://mhf1x.vercel.app/patcher/)
