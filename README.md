<div align="center">

# MHF1X

**Monster Hunter Freedom, with everything the game never told you**

A free mod for Monster Hunter Freedom 1 on the PSP (USA, ULUS-10084), for PPSSPP on PC and Android

Inspired by [Whetstone](https://whetstone.vallode.com/), the mod for Freedom Unite

[![Website](https://img.shields.io/badge/website-mhf1x.vercel.app-24b152?style=for-the-badge)](https://mhf1x.vercel.app)
[![Version](https://img.shields.io/badge/version-1.26.1-e3c33a?style=for-the-badge)](CHANGELOG.md)
[![License](https://img.shields.io/badge/license-MIT-7a5243?style=for-the-badge)](LICENSE)

[**Patch your game**](https://mhf1x.vercel.app/patcher/) · [**MHX for Android**](https://mhf1x.vercel.app/download/MHX.apk) · [**MHX for Windows**](https://mhf1x.vercel.app/download/MHX.zip) 

[Features](docs/FEATURES.md) · [Guide](docs/GUIDE.md) · [Changelog](CHANGELOG.md) · [Testing](docs/TESTING.md) · [What comes next](docs/ROADMAP.md)

</div>

[![MHF1X, call for help, see who hunts, join a running hunt, find the weak spot](docs/banner.webp)](https://mhf1x.vercel.app)

## Play

1. Get an ISO of your own disc: USA, ULUS-10084. To update, the game you have with MHF1X is as good.
2. Open the [patcher](https://mhf1x.vercel.app/patcher/), choose the ISO, the settings if you like, and save the new one. Nothing is uploaded. Or let [MHX](docs/GUIDE.md#mhx-connect) do it.
3. Open the new ISO in PPSSPP and load your save **in the game**, not a savestate.
4. Press START and choose **MHF1X Options** to pick what you want to see.

Your save works with and without the mod. [If something goes wrong](docs/GUIDE.md#problems)

## What it adds

<!-- features, by npm run features -->
| | |
|---|---|
| <img src="web/public/screens/live/sos-fired.webp" width="430" alt="Call for help"> | <img src="web/public/screens/live/quest-board.webp" width="430" alt="See who hunts"> |
| **[Call for help](docs/FEATURES.md#sos-flares)**<br>Fire an SOS flare, even in the middle of a hunt. Hunters in every world and on every server see it. | **[See who hunts](docs/FEATURES.md#quest-board)**<br>A board in the village and in the hall shows every open quest, with its hunters and the time left. |
| <img src="web/public/screens/live/joined.webp" width="430" alt="Join a running hunt"> | <img src="web/public/screens/live/weakness.webp" width="430" alt="Find the weak spot"> |
| **[Join a running hunt](docs/FEATURES.md#join-mid-hunt)**<br>Come in while the others fight. You start at the camp, with the host's time left. | **[Find the weak spot](docs/FEATURES.md#weakness)**<br>What hurts each part of a monster most, in color. Look it up at the quest counter, before you go. |

**And much more in your game**: [all 56 features](docs/FEATURES.md) with pictures.

| | |
|---|---|
| [**Hunt**](docs/FEATURES.md#hunt) | Damage numbers · Ailments · Breakable parts · Sharpness bar · Party ping · Hold to gather · Action ring · Spots on the map · Quick combine · Longer carving · Quest time |
| [**Drops**](docs/FEATURES.md#drops) | Quest rewards · Carves · Gathering |
| [**Smith**](docs/FEATURES.md#smith) | Materials at the smith · Wishlist · Armor set search · The smith in a quest |
| [**Town**](docs/FEATURES.md#town) | Bigger boxes · Item sets · Farm menu · Meal forecast · Felyne skills · Boxes nearby · Meals in the hall · True attack · PS2 bonuses |
| [**Online**](docs/FEATURES.md#online) | Servers in the game · List of halls · See the others · Event quests · Treasure hunts alone |
| [**MHX Connect**](docs/FEATURES.md#mhx-connect) | MHX on your phone · Your phone as the server · SOS flares in MHX · Four games, one Play button · All servers with their halls · Your PC as the server · Add any server · Who came and left |
| [**Feel**](docs/FEATURES.md#feel) | 60 FPS (test) · Faster loading · Input buffer · Roll protection · Camera · Buttons that count · Yian Garuga · Friendship · One options screen |
<!-- end -->

Almost everything [can be switched off](docs/GUIDE.md#options).

**[MHX](docs/GUIDE.md#mhx-connect)**, the app for Android and Windows, patches the game, sets up PPSSPP, shows who is online and runs a server for your own network.

## Documents

| For players | For developers |
|---|---|
| [Features](docs/FEATURES.md): everything the mod does, with pictures. [Guide](docs/GUIDE.md): how to use it | [Contributing](docs/CONTRIBUTING.md): the source, the build, the website, a release |
| [Testing](docs/TESTING.md): what is tested. [What comes next](docs/ROADMAP.md): the plan, and where to suggest something | [Debugging](docs/DEBUGGING.md): debug builds, and reading the running game |
| [Changelog](CHANGELOG.md): every version | [Technical notes](docs/SPEC.md): the game's addresses and structures |

| Folder | What is in it |
|---|---|
| `asm/` | the mod, in MIPS assembly |
| `scripts/` | the build, and the tools that read the game |
| `mhx/` | [MHX](mhx/README.md) for Android and Windows |
| `sos/` | the [service](sos/README.md) for SOS flares and quest boards |
| `web/` | the website with the patcher, and the pictures of the game on this page |

To build it, with Python 3.11 and [armips](https://github.com/Kingcom/armips) 0.11.0: `python scripts/build_patch.py your_game.iso`

## Thanks

To [Vallode](https://github.com/vallode) for [Whetstone](https://whetstone.vallode.com/), the overhaul mod for Monster Hunter Freedom Unite that inspired this one.
If you play Freedom Unite, play it with Whetstone.

Saves from Europe and Japan: the [save converter](https://mhf1x.vercel.app/save-converter/) takes them to any version, thanks to svanheulen's
[mhef](https://github.com/svanheulen/mhef).

## License

Made by [Alaa El-Daour](https://github.com/xalaad). MIT for the code, see [LICENSE](LICENSE). The game, its data, artwork and
music belong to Capcom. This project has nothing to do with Capcom, and contains no ISO: please don't ask for one.
