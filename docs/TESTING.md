# Testing

Everything MHF1X does, from patching the game to hunting together: **67 of 96** tests passed. Last change on January 2, 2027.

[As a page to tick off](https://mhf1x.vercel.app/testing/) · [Something does not work](https://github.com/xalaad/MHF1X/issues) · [Patch your game](https://mhf1x.vercel.app/patcher/) · [What comes next](ROADMAP.md) · [Changelog](../CHANGELOG.md)

| | Passed | |
|---|---|---|
| [Patch and start](#patch-and-start) | 4 of 4 | Offline |
| [MHF1X Options](#mhf1x-options) | 3 of 5 | Offline |
| [In a hunt](#in-a-hunt) | 8 of 12 | Offline |
| [Controls, camera and 60 FPS](#controls-camera-and-60-fps) | 7 of 8 | Offline |
| [Drop list](#drop-list) | 2 of 4 | Offline |
| [Village and hall](#village-and-hall) | 7 of 8 | Offline |
| [Kokoto Farm](#kokoto-farm) | 3 of 3 | Offline |
| [Smith, wishlist and armor sets](#smith-wishlist-and-armor-sets) | 2 of 3 | Offline |
| [Quests](#quests) | 0 of 4 | Offline |
| [Going online](#going-online) | 5 of 5 | Online |
| [Hunting together](#hunting-together) | 7 of 9 | Online |
| [Quest boards and joining](#quest-boards-and-joining) | 7 of 10 | Online |
| [Private worlds](#private-worlds) | 2 of 3 | Online |
| [SOS Flares](#sos-flares) | 6 of 8 | Online |
| [MHX, the app for the phone and the PC](#mhx-the-app-for-the-phone-and-the-pc) | 4 of 10 | Online |

## Offline

### Patch and start

4 of 4 passed. Needs your own ISO (USA, ULUS-10084), the original or one with MHF1X.

- [x] **1. Patch your original ISO and save the new game.**<br>
  It finishes with MHF1X in the name of the file. An ISO that was patched before is refused, with the reason.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`start-patch`](https://mhf1x.vercel.app/testing/#start)</sub>
- [x] **2. Start the new game and load your save in the game, not a savestate.**<br>
  Your hunter, items, equipment and quests are as before.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`start-load-save`](https://mhf1x.vercel.app/testing/#start)</sub>
- [x] **3. Patch the original again with a newer version and load the same save.**<br>
  Your MHF1X Options are still set as you left them.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`start-update`](https://mhf1x.vercel.app/testing/#start)</sub>
- [x] **4. Start the same ISO on an Android phone.**<br>
  It loads your save and runs as fast as the original.<br>
  <sub>Passed with 1.24.0 (Phone), December 31, 2026 · [`start-phone-start`](https://mhf1x.vercel.app/testing/#start)</sub>

### MHF1X Options

3 of 5 passed.

- [x] **1. Press START in the village, in the Gathering Hall and in a quest, and open MHF1X Options.**<br>
  The same screen everywhere: Monster, Display, Camera, Controls, Items, Online, Town and System.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`options-open`](https://mhf1x.vercel.app/testing/#options)</sub>
- [x] **2. Change options with left and right, and the group with L and R.**<br>
  Every option shows what it does, and no text leaves its place.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`options-change`](https://mhf1x.vercel.app/testing/#options)</sub>
- [x] **3. Change two options, close PPSSPP and start the game again.**<br>
  They are still changed.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`options-kept`](https://mhf1x.vercel.app/testing/#options)</sub>
- [ ] **4. On the title screen open Options, go up to MHF1X Options, and change one before you load your save.**<br>
  The screen is the one from the START menu, and the change is there in the game.<br>
  <sub>To test · [`options-title`](https://mhf1x.vercel.app/testing/#options)</sub>
- [ ] **5. Switch every option off, one after the other.**<br>
  Its display or function is gone, and the game's own is untouched.<br>
  <sub>To test · [`options-off`](https://mhf1x.vercel.app/testing/#options)</sub>

### In a hunt

8 of 12 passed.

- [x] **1. Fight a large monster.**<br>
  Its health and ailments are shown at the bottom left and change with every hit.<br>
  <sub>Passed with 1.21.6 (PC), December 31, 2026 · [`hunt-health`](https://mhf1x.vercel.app/testing/#hunt)</sub>
- [x] **2. Hit it with a weapon that has an element.**<br>
  The damage floats up at the hit: raw, element and ailment each in its color.<br>
  <sub>Passed with 1.21.6 (PC), December 31, 2026 · [`hunt-damage`](https://mhf1x.vercel.app/testing/#hunt)</sub>
- [x] **3. Hunt two large monsters in one area.**<br>
  Each has its own bar.<br>
  <sub>Passed with 1.22.0 (PC), December 31, 2026 · [`hunt-two`](https://mhf1x.vercel.app/testing/#hunt)</sub>
- [ ] **4. Hit one wing, the head and the tail until they break.**<br>
  Only that part's number falls. Its icon goes dark when the part really breaks.<br>
  <sub>To test · [`hunt-parts`](https://mhf1x.vercel.app/testing/#hunt)</sub>
- [x] **5. Hit until the color of the sharpness drops, then use a whetstone.**<br>
  The line in the blade gets shorter, changes its color, and is full again after the whetstone.<br>
  <sub>Passed with 1.21.6 (PC), December 31, 2026 · [`hunt-sharpness`](https://mhf1x.vercel.app/testing/#hunt)</sub>
- [x] **6. Finish a hunt and look at the screen with the reward money.**<br>
  Quest Time is under Current Money, in the same style. It is the time you really took. The screen with the guild points has none.<br>
  <sub>Passed with 1.25.1 (PC), January 1, 2027 · [`hunt-time`](https://mhf1x.vercel.app/testing/#hunt)</sub>
- [x] **7. Take a gathering quest and end it early with the Paw Pass Ticket.**<br>
  Quest Time is the few minutes you took, not the whole limit.<br>
  <sub>Passed with 1.25.1 (PC), January 1, 2027 · [`hunt-time-gathering`](https://mhf1x.vercel.app/testing/#hunt)</sub>
- [x] **8. Hold circle at a gathering place, and at a monster to carve it.**<br>
  One item after the other, without letting go.<br>
  <sub>Passed with 1.18.0 (PC), December 29, 2026 · [`hunt-hold`](https://mhf1x.vercel.app/testing/#hunt)</sub>
- [ ] **9. Stand at a gathering place, ore, bugs and a dead monster in a quest, and at the places of the farm. Gather at each.**<br>
  The right icon appears above the place, and the edge is full when the item comes.<br>
  <sub>To test · [`hunt-ring`](https://mhf1x.vercel.app/testing/#hunt)</sub>
- [ ] **10. Look at the map of a quest, with a Map and without, then use up a gathering place.**<br>
  The icons are where the places are. The used up one disappears.<br>
  <sub>To test · [`hunt-spots`](https://mhf1x.vercel.app/testing/#hunt)</sub>
- [x] **11. Hold L and press R with things in the pouch that go together, choose one and let go of L.**<br>
  The bar shows what you can make, and letting go makes it. R once more shows your items again.<br>
  <sub>Passed with 1.26.0 (PC), January 1, 2027 · [`hunt-combine`](https://mhf1x.vercel.app/testing/#hunt)</sub>
- [ ] **12. Hurt a monster in a quest where it can flee, fail the quest and take it again.**<br>
  It still has the damage. After a kill it is a new one with full health.<br>
  <sub>To test · [`hunt-ghost`](https://mhf1x.vercel.app/testing/#hunt)</sub>

### Controls, camera and 60 FPS

7 of 8 passed.

- [x] **1. Press the next attack or a roll while the last move still runs.**<br>
  It follows by itself when the move ends.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`feel-buffer`](https://mhf1x.vercel.app/testing/#feel)</sub>
- [x] **2. The same with every kind of weapon, also the bowguns.**<br>
  It follows with each of them, and nothing happens that you did not press.<br>
  <sub>Passed with 1.26.2 (PC), January 2, 2027 · [`feel-buffer-weapons`](https://mhf1x.vercel.app/testing/#feel)</sub>
- [x] **3. The same with 60 FPS off.**<br>
  It works as well as with 60 FPS.<br>
  <sub>Passed with 1.26.2 (PC), January 2, 2027 · [`feel-buffer-30`](https://mhf1x.vercel.app/testing/#feel)</sub>
- [x] **4. Tap triangle and circle quickly, many times, with the weapon out.**<br>
  Every tap counts. Both together are still their own move.<br>
  <sub>Passed with 1.26.2 (PC), January 2, 2027 · [`feel-taps`](https://mhf1x.vercel.app/testing/#feel)</sub>
- [x] **5. Change distance, height, angle and speed of the camera.**<br>
  It changes at once and stays for the next quest.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`feel-camera`](https://mhf1x.vercel.app/testing/#feel)</sub>
- [x] **6. Switch 60 FPS on and run, turn the camera and fight.**<br>
  Smooth, without flicker on body, arms or menus. The speed of the game is the same.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`feel-fps`](https://mhf1x.vercel.app/testing/#feel)</sub>
- [ ] **7. 60 FPS on a phone, for a whole hunt.**<br>
  It stays smooth, and the phone does not get slow.<br>
  <sub>To test · [`feel-fps-phone`](https://mhf1x.vercel.app/testing/#feel)</sub>
- [x] **8. Roll through an attack, with 60 FPS and without.**<br>
  Both keep you safe for the same time.<br>
  <sub>Passed with 1.22.0 (PC), December 31, 2026 · [`feel-roll`](https://mhf1x.vercel.app/testing/#feel)</sub>

### Drop list

2 of 4 passed.

- [x] **1. At a quest counter, press triangle on a quest.**<br>
  Rewards, drops, gathering and weaknesses of this quest, and circle goes back to it.<br>
  <sub>Passed with 1.21.6 (PC), December 31, 2026 · [`drops-counter`](https://mhf1x.vercel.app/testing/#drops)</sub>
- [x] **2. In the quest, press START and then triangle.**<br>
  The same lists.<br>
  <sub>Passed with 1.21.6 (PC), December 31, 2026 · [`drops-in-quest`](https://mhf1x.vercel.app/testing/#drops)</sub>
- [ ] **3. Finish the quest and compare.**<br>
  Every reward you got is on its list.<br>
  <sub>To test · [`drops-true`](https://mhf1x.vercel.app/testing/#drops)</sub>
- [ ] **4. Open the drops of an event quest, then of a normal one.**<br>
  Each has its own list.<br>
  <sub>To test · [`drops-events`](https://mhf1x.vercel.app/testing/#drops)</sub>

### Village and hall

7 of 8 passed.

- [x] **1. Open the item box in the village and the one in the hall.**<br>
  The same boxes as in your house, and weapon and armor change at once.<br>
  <sub>Passed with 1.21.6 (PC), December 31, 2026 · [`town-box`](https://mhf1x.vercel.app/testing/#town)</sub>
- [x] **2. Save the pouch as an item set, use some items, and load the set.**<br>
  The pouch is full again, and nothing is lost.<br>
  <sub>Passed with 1.21.6 (PC), December 31, 2026 · [`town-sets`](https://mhf1x.vercel.app/testing/#town)</sub>
- [x] **3. At the hall's item box choose Combine and make one, then all.**<br>
  It uses only what is in the box, and the result goes into the box. The pouch stays as it is, and a full box refuses.<br>
  <sub>Passed with 1.26.1 (PC), January 1, 2027 · [`town-combine`](https://mhf1x.vercel.app/testing/#town)</sub>
- [x] **4. Finish a quest. On the reward screen choose Send to Item Box and send one item with X, then the rest with triangle.**<br>
  The items are in the box, and nothing is lost. With a full box, what does not fit stays on the screen.<br>
  <sub>Passed with 1.26.1 (PC), January 2, 2027 · [`town-rewards`](https://mhf1x.vercel.app/testing/#town)</sub>
- [ ] **5. Put items on the last page of the box, save, close the game and load.**<br>
  They are still there.<br>
  <sub>To test · [`town-pages`](https://mhf1x.vercel.app/testing/#town)</sub>
- [x] **6. Order a meal in the kitchen.**<br>
  Meal Forecast shows the effect before you eat, and that is the one you get.<br>
  <sub>Passed with 1.21.6 (PC), December 31, 2026 · [`town-meal`](https://mhf1x.vercel.app/testing/#town)</sub>
- [x] **7. Hire a cat.**<br>
  Its Felyne skills and their chance are beside it.<br>
  <sub>Passed with 1.21.6 (PC), December 31, 2026 · [`town-cats`](https://mhf1x.vercel.app/testing/#town)</sub>
- [x] **8. Eat at a long table in the hall, then hunt.**<br>
  Health, stamina and the skill are as after a normal meal.<br>
  <sub>Passed with 1.21.6 (PC), December 31, 2026 · [`town-hall-kitchen`](https://mhf1x.vercel.app/testing/#town)</sub>

### Kokoto Farm

3 of 3 passed.

- [x] **1. Open the farm's box and choose Harvest All.**<br>
  The report lists everything, and it is in your item box.<br>
  <sub>Passed with 1.21.6 (PC), December 31, 2026 · [`farm-harvest`](https://mhf1x.vercel.app/testing/#farm)</sub>
- [x] **2. Plant and fertilize the fields from the menu.**<br>
  The seeds are gone from the box, and after a quest the crops are there.<br>
  <sub>Passed with 1.17.1 (PC), December 29, 2026 · [`farm-plant`](https://mhf1x.vercel.app/testing/#farm)</sub>
- [x] **3. Do the same from the farm's box in the Gathering Hall.**<br>
  It works as at the farm.<br>
  <sub>Passed with 1.21.6 (PC), December 31, 2026 · [`farm-hall`](https://mhf1x.vercel.app/testing/#farm)</sub>

### Smith, wishlist and armor sets

2 of 3 passed.

- [x] **1. At the smith, press triangle on a weapon or armor.**<br>
  What it needs, what you have, and where to get the rest.<br>
  <sub>Passed with 1.21.6 (PC), December 31, 2026 · [`smith-materials`](https://mhf1x.vercel.app/testing/#smith)</sub>
- [x] **2. Press square there, then open the wishlist from START anywhere.**<br>
  The piece is on it with what is still missing, also after a restart.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`smith-wishlist`](https://mhf1x.vercel.app/testing/#smith)</sub>
- [ ] **3. Search an armor set by skill and wear exactly what it says.**<br>
  The status page shows the skill. Without one of the pieces it is gone.<br>
  <sub>To test · [`smith-skills`](https://mhf1x.vercel.app/testing/#smith)</sub>

### Quests

0 of 4 passed.

- [ ] **1. Take an event quest from the hall's guild girl, and finish it.**<br>
  It loads, and you get its reward.<br>
  <sub>To test · [`quests-event`](https://mhf1x.vercel.app/testing/#quests)</sub>
- [ ] **2. Start each of the 19 event quests once.**<br>
  The map loads, and the monster is there.<br>
  <sub>To test · [`quests-event-all`](https://mhf1x.vercel.app/testing/#quests)</sub>
- [ ] **3. Play a treasure hunt offline, to its end.**<br>
  Your pouch is put away, and comes back afterwards.<br>
  <sub>To test · [`quests-treasure`](https://mhf1x.vercel.app/testing/#quests)</sub>
- [ ] **4. Play several quests in a row for an hour.**<br>
  No slowdown, no missing text and no freeze.<br>
  <sub>To test · [`quests-long`](https://mhf1x.vercel.app/testing/#quests)</sub>

## Online

### Going online

5 of 5 passed. PPSSPP with networking on. MHX sets it up by itself.

- [x] **1. Talk to the lady at the hall's door and play online.**<br>
  Only servers that answer are listed, with their ping and hunters.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`connect-servers`](https://mhf1x.vercel.app/testing/#connect)</sub>
- [x] **2. Choose a server and a world.**<br>
  Public, Low Rank, High Rank and Events, with the hunters in every hall.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`connect-worlds`](https://mhf1x.vercel.app/testing/#connect)</sub>
- [x] **3. Two devices in the same Wi-Fi, without the internet.**<br>
  One finds the other's server by itself.<br>
  <sub>Passed with 1.21.5 (Phone and PC), December 30, 2026 · [`connect-local`](https://mhf1x.vercel.app/testing/#connect)</sub>
- [x] **4. In the hall, talk to the Felyne beside the quest board.**<br>
  Change World takes you to another world, hall or server without going back to the village.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`connect-change`](https://mhf1x.vercel.app/testing/#connect)</sub>
- [x] **5. Look at the names in the hall's table and in the hunt.**<br>
  Every hunter has a signal and a ping. Alone and offline there is none.<br>
  <sub>Passed with 1.24.0 (Phone and PC), December 31, 2026 · [`connect-signal`](https://mhf1x.vercel.app/testing/#connect)</sub>

### Hunting together

7 of 9 passed. At least two hunters, both with this version.

- [x] **1. Walk in a circle in the hall.**<br>
  The other one sees a circle.<br>
  <sub>Passed with 1.23.0 (Phone and PC), December 31, 2026 · [`together-hall`](https://mhf1x.vercel.app/testing/#together)</sub>
- [x] **2. Leave the hall, look at the list of halls, and come back.**<br>
  The others see you again, and you see them.<br>
  <sub>Passed with 1.26.1 (PC), January 1, 2027 · [`together-back`](https://mhf1x.vercel.app/testing/#together)</sub>
- [x] **3. Finish a hunt with two hunters, one on a phone and one on a PC.**<br>
  Monsters are at the same place on both, and both get the rewards.<br>
  <sub>Passed with 1.24.0 (Phone and PC), December 31, 2026 · [`together-two`](https://mhf1x.vercel.app/testing/#together)</sub>
- [x] **4. Kill a small monster on each device.**<br>
  It dies at the same place on both.<br>
  <sub>Passed with 1.24.0 (Phone and PC), December 31, 2026 · [`together-small`](https://mhf1x.vercel.app/testing/#together)</sub>
- [x] **5. Three hunters go through all areas of the volcano, together and each alone.**<br>
  Monsters have the same health and lead the same way for everybody, and nobody is stuck between two areas.<br>
  <sub>Passed with 1.26.1 (PC), January 1, 2027 · [`together-areas`](https://mhf1x.vercel.app/testing/#together)</sub>
- [ ] **6. Finish a hunt with three or four hunters.**<br>
  Everybody sees the same monsters, health and names, and nobody is disconnected.<br>
  <sub>To test · [`together-four`](https://mhf1x.vercel.app/testing/#together)</sub>
- [x] **7. Change weapon and armor at the hall's box.**<br>
  The others see it a moment later.<br>
  <sub>Passed with 1.26.1 (PC), January 1, 2027 · [`together-gear`](https://mhf1x.vercel.app/testing/#together)</sub>
- [x] **8. Three hunters change weapon and armor at the hall's box at the same time, while one leaves the hall and comes back.**<br>
  Nobody's game freezes, and in the end everybody looks the same on every device.<br>
  <sub>Passed with 1.26.1 (PC), January 1, 2027 · [`together-gear-all`](https://mhf1x.vercel.app/testing/#together)</sub>
- [ ] **9. Hunt with somebody who has the original game.**<br>
  The hunt works. They only don't have what the mod adds.<br>
  <sub>To test · [`together-original`](https://mhf1x.vercel.app/testing/#together)</sub>

### Quest boards and joining

7 of 10 passed. At least two hunters.

- [x] **1. Open the board beside the village elder.**<br>
  Every open quest of the server, with its paper, drops, hunters and time left.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`board-village`](https://mhf1x.vercel.app/testing/#board)</sub>
- [x] **2. Open the board in the hall.**<br>
  The same quests, and the others' new ones appear by themselves.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`board-hall`](https://mhf1x.vercel.app/testing/#board)</sub>
- [x] **3. Press X on a quest in another world.**<br>
  You come to its hall and into the quest by yourself.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`board-join`](https://mhf1x.vercel.app/testing/#board)</sub>
- [x] **4. Join a hunt that is running.**<br>
  You start at the camp with the host's time left. Dead monsters are dead, and the others as hurt as they are.<br>
  <sub>Passed with 1.26.1 (PC), January 1, 2027 · [`board-middle`](https://mhf1x.vercel.app/testing/#board)</sub>
- [x] **5. Two hunters join a running hunt at the same moment.**<br>
  Both come in, one after the other. The second one needs about half a minute.<br>
  <sub>Passed with 1.26.1 (PC), January 1, 2027 · [`board-middle-two`](https://mhf1x.vercel.app/testing/#board)</sub>
- [x] **6. Faint while somebody joins, and once more after that.**<br>
  You wake up at the camp, the newcomer comes in, and everybody counts the same faints.<br>
  <sub>Passed with 1.26.1 (PC), January 1, 2027 · [`board-middle-faint`](https://mhf1x.vercel.app/testing/#board)</sub>
- [ ] **7. With two hunters in the hunt already, a third and a fourth join in the middle.**<br>
  All four see each other, and the monsters are the same for all.<br>
  <sub>To test · [`board-middle-four`](https://mhf1x.vercel.app/testing/#board)</sub>
- [ ] **8. Phone joins the PC in the middle of a hunt, then the PC joins the phone.**<br>
  It works in both directions.<br>
  <sub>To test · [`board-both-ways`](https://mhf1x.vercel.app/testing/#board)</sub>
- [ ] **9. Try to join in the last 10 minutes.**<br>
  The board says that it is closed.<br>
  <sub>To test · [`board-last`](https://mhf1x.vercel.app/testing/#board)</sub>
- [x] **10. Post a quest with a password.**<br>
  The board shows that it has one. Only the right password lets you in, also in the middle of the hunt.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`board-password`](https://mhf1x.vercel.app/testing/#board)</sub>

### Private worlds

2 of 3 passed. At least two hunters.

- [x] **1. Two hunters enter the same private code.**<br>
  They meet in the same hall. With another code they don't.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`private-code`](https://mhf1x.vercel.app/testing/#private)</sub>
- [x] **2. Look at the board from outside.**<br>
  A private quest is only there for those with the code, and never on this site, in MHX or in the statistics.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`private-board`](https://mhf1x.vercel.app/testing/#private)</sub>
- [ ] **3. Phone and PC in one private world, with a quest that has a password too.**<br>
  Both are asked for what they need, and hunt together.<br>
  <sub>To test · [`private-phone`](https://mhf1x.vercel.app/testing/#private)</sub>

### SOS Flares

6 of 8 passed. Two hunters, best on two different servers or worlds.

- [x] **1. Post a quest and fire a flare: START, SOS Flares.**<br>
  It is in the list in the game, on this site and in MHX within seconds.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`sos-fire`](https://mhf1x.vercel.app/testing/#sos)</sub>
- [x] **2. Fire one in the middle of a hunt.**<br>
  The same, with the time that is left.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`sos-hunt`](https://mhf1x.vercel.app/testing/#sos)</sub>
- [x] **3. Be in the village or hall while somebody else fires one.**<br>
  A notice says who calls, and with several flares it goes from one to the next.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`sos-notice`](https://mhf1x.vercel.app/testing/#sos)</sub>
- [x] **4. Accept a flare from another world.**<br>
  You come to the hall and into the quest without another step.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`sos-accept`](https://mhf1x.vercel.app/testing/#sos)</sub>
- [ ] **5. Accept a flare from another server.**<br>
  MHX or PPSSPP changes the server, and the game goes on from there.<br>
  <sub>To test · [`sos-server`](https://mhf1x.vercel.app/testing/#sos)</sub>
- [x] **6. Finish or cancel the quest.**<br>
  A message says so to everybody, and the flare is gone.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`sos-ends`](https://mhf1x.vercel.app/testing/#sos)</sub>
- [x] **7. The host closes the game without a word.**<br>
  Flare and quest are gone within 3 minutes.<br>
  <sub>Passed with 1.25.0 (PC), January 1, 2027 · [`sos-lost`](https://mhf1x.vercel.app/testing/#sos)</sub>
- [ ] **8. Close MHX on the phone, and let somebody fire a flare.**<br>
  The phone still shows a notification.<br>
  <sub>To test · [`sos-closed`](https://mhf1x.vercel.app/testing/#sos)</sub>

### MHX, the app for the phone and the PC

4 of 10 passed. Android 8 or newer, Windows 10 or 11.

- [ ] **1. Install the new MHX.apk over the old one.**<br>
  Your name, folders and servers are kept.<br>
  <sub>To test · [`mhx-install`](https://mhf1x.vercel.app/testing/#mhx)</sub>
- [x] **2. On the phone: open the folder with your original ISO and press Get MHF1X.**<br>
  The new game is made beside it, and starts.<br>
  <sub>Passed with 1.4 (Phone), January 1, 2027 · [`mhx-phone-patch`](https://mhf1x.vercel.app/testing/#mhx)</sub>
- [ ] **3. On the phone or the PC: make the new game from one that has MHF1X already, and change a setting before you start.**<br>
  The game starts with this setting, and what you change in the game later stays.<br>
  <sub>To test · [`mhx-patch-again`](https://mhf1x.vercel.app/testing/#mhx)</sub>
- [x] **4. On the phone: choose a server and press Play.**<br>
  PPSSPP starts the game with this server and your name.<br>
  <sub>Passed with 1.4 (Phone), January 1, 2027 · [`mhx-phone-play`](https://mhf1x.vercel.app/testing/#mhx)</sub>
- [ ] **5. On the phone: switch its own server on, and join from another device.**<br>
  Both hunt together, in the Wi-Fi and on the hotspot.<br>
  <sub>To test · [`mhx-phone-host`](https://mhf1x.vercel.app/testing/#mhx)</sub>
- [x] **6. On the PC: press Get MHF1X.**<br>
  The new game is made from your original, and the cover stays the game's own.<br>
  <sub>Passed with 1.4 (PC), January 1, 2027 · [`mhx-pc-patch`](https://mhf1x.vercel.app/testing/#mhx)</sub>
- [x] **7. On the PC: choose a server and press Play.**<br>
  PPSSPP starts the game with this server and your name.<br>
  <sub>Passed with 1.4 (PC), January 1, 2027 · [`mhx-pc-play`](https://mhf1x.vercel.app/testing/#mhx)</sub>
- [ ] **8. PC on the cable, phone in the Wi-Fi of the same router: switch the PC's server on.**<br>
  The phone finds it.<br>
  <sub>To test · [`mhx-pc-cable`](https://mhf1x.vercel.app/testing/#mhx)</sub>
- [ ] **9. PC without any network: let it open its own Wi-Fi.**<br>
  The phone joins with the name and password shown, and both hunt together.<br>
  <sub>To test · [`mhx-pc-wifi`](https://mhf1x.vercel.app/testing/#mhx)</sub>
- [ ] **10. Open MHX, then press the button that checks again in Settings.**<br>
  It says which MHX and which MHF1X are the newest. When there is a newer MHX, a button on the first page says so and loads it.<br>
  <sub>To test, new in 1.5 · [`mhx-newer`](https://mhf1x.vercel.app/testing/#mhx)</sub>

<sub>Made from `web/src/data/testing.json` (status, version and date) and `web/src/locales/en/testing.json` (texts) with `npm run testing` in `web/`.</sub>
