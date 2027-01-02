# Contributing

## Rules

- **No game files**, in commits, issues or releases: no ISO, executable, overlay, memory dump,
  savestate, event quest file or disassembly listing. Addresses and descriptions of structures are fine.
- Don't copy code from mods without a license. SPEC.md, section 5, lists the ones we know.
- Say how you found an address and whether you saw it work in the game or only inferred it.

## Where things are

| File in `asm/` | Contents |
|---|---|
| `main.asm` | the hooks, and the order of the other files |
| `config.asm` | default settings, positions, limits |
| `game.asm` | the game's addresses and structures |
| `records.asm` | layouts of the mod's own tables |
| `hud.asm` | the per-frame hook and shared drawing code |
| `panel.asm` | name, HP bar, status buildup |
| `parts.asm` | breakable parts |
| `numbers.asm` | the hit hook and floating numbers |
| `hall.asm` | the item boxes, the farm's boxes, and the kitchen in the Gathering Hall |
| `online.asm` | tells the other players about new equipment and meals |
| `net_gate.asm` | opens the online screen before the game connects, and joins the chosen hall |
| `net.asm`, `net_draw.asm` | the online screen: asking the servers, and drawing. Read from the disc when it opens |
| `hunters.asm` | which hunters are drawn in an online hall |
| `party.asm`, `ping.asm`, `ping_gate.asm` | signal and ping of the other hunters, and the mod's own channel between games |
| `hall_moves.asm` | smoother walking of others in the hall |
| `small.asm`, `small_gate.asm` | small monsters that are the same for everybody |
| `sharpness.asm` | the sharpness line in the blade |
| `result.asm` | the time a quest took |
| `sets.asm` | the item sets |
| `gather.asm`, `gather_gate.asm` | the action ring, and the spots on the map |
| `combine.asm`, `combine_gate.asm` | quick combine in the item bar |
| `drops.asm` | the drop list, with the gathering places |
| `weakness.asm` | the drop list's Weakness tab |
| `smith.asm` | opens the materials screens at the smith and in quests; the wishlist |
| `screens.asm`, `screens_draw.asm` | the materials screens: materials, wishlist, armor sets |
| `smooth.asm`, `smooth_blend.asm` | 60 FPS: when each picture is drawn, and what is halfway in it |
| `extra.asm`, `extra_gate.asm` | the 3 MB behind the game's memory: what is in it, and how it gets there |
| `dodge.asm` | how long a roll or hop is safe; in debug builds also the ways to `debug.asm` |
| `debug.asm` | only in debug builds: the movement table, the log and the button delay |
| `search.asm`, `ways.asm` | the search for armor sets; `ways.asm` has which pieces fit, and the order |
| `settings.asm` | the settings, their defaults and their file |
| `options.asm` | the Options screen and its groups |
| `settings_texts.asm` | the texts of the options, in gaps of the game's table of letters |
| `play.asm` | gathering, supplies, carving time, camera, map size, true attack, PS2 bonuses |
| `boxes.asm`, `boxes_boot.asm`, `boxes_lobby.asm` | the bigger item and equipment boxes |
| `farm.asm`, `farm_menu.asm` | the farm's harvest, planting and menu |
| `kitchen.asm` | the Meal Forecast: effects and skill chances |
| `cats.asm` | the skills of a cat, in the kitchen and at the lady who hires them |
| `fixes.asm` | repairs of the game's own bugs |
| `report.asm` | tells the SOS service which quest this hunter leads, and asks it for quests and flares |
| `board.asm`, `board_paper.asm`, `board_gate.asm` | the quest board: its list, the quest's paper, and the ways to it |
| `village.asm`, `village_gate.asm` | the quest board beside the village elder |
| `halls.asm` | the Felyne beside the hall's quest board, who changes the world |
| `private.asm` | the private world's code and the passwords of quests |
| `posted.asm` | tells a quest again to hunters who came into the hall later |
| `late.asm` | lets a hunter into a hunt that is already running |
| `figures.asm` | asks again for hunters who would stay invisible in a hall |
| `menu.asm`, `menu_gate.asm` | the START menu with eight rows, and the notice of SOS flares |
| `toast.asm` | the pop-ups in the middle of the screen |
| `buffer.asm` | the input buffer |
| `files.asm` | faster loading |
| `inputs.asm` | only in debug builds: every press, and what the game made of it |
| `events.asm` | the quest list's Event entry, and reading quests from the disc |
| `data.asm` | variables, colours, statuses, texts |
| `monsters.asm` | names, breakable parts and icons |

`mhx/` is MHX Connect, everything of both apps ([overview](../mhx/README.md)): `mhx/windows/`, `mhx/android/`, and in
`mhx/shared/` the fonts and pictures of both. Each app has its guide, `build.py` and `test.py` in its folder.
`python mhx/windows/build.py` needs only Windows, `python mhx/android/build.py` the Android SDK and Java.

## How the patch works

`BOOT.BIN` on the disc is the decrypted executable. The build puts a patched copy in place of
`EBOOT.BIN`: one `jal` in the HUD routine now goes to our code. That sits in the unused part of a table for Japanese letters,
`MOD_START` in `asm/game.asm`; the build prints how much is free. New texts and small tables fit best in the gaps
of the same table (`GAPS`), 320 bytes each.
Screens that are only needed while they are open can stay on the disc: `screens.asm` is assembled to a file of its own,
and read into the room of the event quest when it is opened. New screens should do the same.
Others in the START menus, some in quests (`game_task.ovl`), one at the end of the hit calculation and one in the kitchen menu (`game_sub.ovl`) and some at the
quest counter and on the cards of cats (`lobby_task.ovl`) do the same; the overlays are patched inside `DATA.BIN`.
The event quests go into a gap of zeros between two files, and are read by sector.
Nothing on the disc moves or changes size, because the game reads some sectors directly.
The build stops if any other byte changes.

## Adding a setting or a group

The steps are at the top of `asm/settings.asm`. A setting goes at the end of its table, because the saved file goes by position;
`SettingOrder` says where it is shown. A row of the START menu is described in `menu.asm`, a pop-up in `toast.asm`.

## The SOS service

`sos/` is a Cloudflare Worker, and [its page](../sos/README.md) is the contract for the game, the website and MHX. For a test without the
real one, run `npm run dev -- --port 27480` there and build the game with `--sos-here`. Never release such a build.

## Building

    python scripts/build_patch.py your_game.iso

You need Python 3.11 or newer and [armips](https://github.com/Kingcom/armips) 0.11.0, on the PATH or in `tools/armips/`. Without an
ISO in the command it takes the only one in the project's folder. The 19 event quests have to be in `quests/60001.bin` to
`60019.bin`. Neither they nor the ISO are in the repository.

It makes an ISO to play and an xdelta patch to share in `output/`, and updates the patch of the website in `web/public/patch/`.
Never share the ISO. Default settings, positions and color limits are in `asm/config.asm`.

To see what the game does while it runs: [debug builds and live reading](DEBUGGING.md).

| Script | What it does |
|---|---|
| `build_patch.py` | assembles the mod and patches a copy of the ISO, with `vcdiff.py` for the patch |
| `live.py`, `read_log.py`, `motions.py` | [read the running game](DEBUGGING.md), its log, and every movement in the ISO |
| `board.py`, `village_board.py`, `chest.py` | the signs of the quest boards, the village's board and the hall's item box, from your disc |
| `options.py` | the settings of the mod, for choosing them before the game is patched |
| `events.py` | the event quests and their English texts |
| `drops.py`, `materials.py`, `weakness.py` | where the quests are on the disc, where every item comes from, the monsters' weaknesses and drawings |
| `gamefiles.py`, `gamedata.py` | read the disc and the game's tables, for all others |
| `export_data.py` | quests, drops, items, weapons, armor and skills as JSON in `dataset/` |
| `export_web.py`, `site_db.py`, `models.py`, `pictures.py` | the website's database, 3D models and pictures |

## Changing the website

It is in `web/`: Next.js with an SQLite file. It needs Node.js 24 and, once, the game's data from your ISO:

    pip install pillow numpy imageio-ffmpeg
    python scripts/export_web.py your_game.iso
    cd web
    npm install
    npm run dev

- `src/app/`: the pages. `src/components/`: what they are made of. `src/lib/data/`: everything that reads the database, only for the server.
- `scripts/site_db.py` (in the project's folder): the tables and their checks. `python scripts/export_web.py --data` makes only the database, in seconds.
- `src/locales/en/`: every text of the site, by its part. New texts go there and not into the code. [How languages work](../web/src/locales/README.md).
- `src/data/features.ts`: the features with their pictures. Their texts are in `src/locales/en/features.json`. `npm run features` writes `docs/FEATURES.md` and the README's part from them. [The guide](GUIDE.md) says how to use them: keep it in step.
- `src/locales/en/changelog-entries.json`: every version. `npm run changelog` writes `CHANGELOG.md` from it.
- `src/data/testing.json`: the status, version and date of every test; their texts are in `src/locales/en/testing.json`. After a test change it there, and `npm run testing` writes `docs/TESTING.md`.
- `src/data/plan.json`: what comes next, with its months; the texts are in `src/locales/en/plan.json`. `npm run plan` writes `docs/ROADMAP.md`.
- `src/lib/kitchen.ts`: the chances of Felyne skills, the same as in `asm/kitchen.asm`. `src/lib/odds.ts`: the rolls of quest rewards. `src/lib/armor.ts`: the search for armor sets.
- `src/lib/psp-save.ts`: opens the encrypted save. `src/lib/save.ts`: the hunter and the wishlist in it. `src/lib/kept.ts`: what the browser remembers. Never add a real save to the project.
- `src/lib/labels.ts`: `rankOf` names the ranks (Village, GH Low, High and G Rank, ...) from a quest's counter and stars. Never show the drop level itself.
- `src/components/pick.tsx` and `find.tsx`: the menu and the search field. Use them instead of `<select>` and `<input type="search">`.
- `src/lib/viewer.ts`: the 3D view.
- `src/lib/patcher.ts`: the patcher. Its result is the same as the build's, byte by byte.
- Only components that react to the visitor are client components. They may only import types from `src/lib/data/`.

Before a pull request: `npm run check` and `npm run build`, then look at the pages you changed with `npm start`.

The finished site needs its address and a host that runs Node.js 24: `SITE_URL=https://your.site npm run build`, then `npm start`.
[mhf1x.vercel.app](https://mhf1x.vercel.app) updates by itself with every push to `main`. The game's data is not in the repository: the
build gets it from the site's private storage, in the version that `web/game-data.json` names. After making new data, run
`npm run save-game` in `web/` and commit that file. `/control/` makes the data again and lets you look into every table, only on your
own computer.

## Things that bite

- `li reg, Label` is two instructions, so it can't go in a delay slot. The build checks this,
  relying on labels being `CamelCase` and constants `UPPER_CASE`.
- `equ` pastes text: put sums in brackets, or `A - B` goes wrong when B is `C + D`.
- armips ignores case in names: a label `Pops` collides with a constant `POPS`.
- Text is queued, at most 128 per layer. Leave room for the game's own.
- armips has no `\n` in texts: write `"one", 10, "two", 0`.
- A savestate brings back the code it was made with. After a rebuild, load the in-game save.

## Before a pull request

    python scripts/build_patch.py --check
    python scripts/build_patch.py --check --debug

This needs armips but no ISO. Then build with your ISO, play a quest with the change, and say in
the pull request what you tested and on what (PPSSPP version, or PSP model and firmware).

## Releasing

1. Change `VERSION` and run `python scripts/build_patch.py` with your ISO, without `--debug` or `--test-memory`.
2. Describe the version in `web/src/locales/en/changelog-entries.json` for players and in `docs/SPEC.md` for developers, and run `npm run changelog` in `web/`. Add what is new to `web/src/data/testing.json`, and run `npm run testing` and `npm run features`.
3. Commit, including `web/public/patch/` and `web/src/data/patch.json`: the website uses them. Every push to `main` updates the live site.
4. Make a release with the tag `v` and the version, with the text of `node scripts/changelog.mjs --notes`. Attach the `.xdelta` file from `output/`. Never attach an ISO.
