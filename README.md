<div align="center">

# MHF1X

**Monster Hunter Freedom, with everything the game never told you**

A free mod for Monster Hunter Freedom 1 on the PSP (USA, ULUS-10084), for PPSSPP on PC and Android

[![Website](https://img.shields.io/badge/website-mhf1x.vercel.app-24b152?style=for-the-badge)](https://mhf1x.vercel.app)
[![Version](https://img.shields.io/badge/version-1.25.1-e3c33a?style=for-the-badge)](CHANGELOG.md)
[![License](https://img.shields.io/badge/license-MIT-7a5243?style=for-the-badge)](LICENSE)

[**Patch your game**](https://mhf1x.vercel.app/patcher/) · [**MHX for Android**](https://mhf1x.vercel.app/download/MHX.apk) · [**MHX for Windows**](https://mhf1x.vercel.app/download/MHX.zip) · [Guide](docs/GUIDE.md) · [Changelog](CHANGELOG.md) · [Testing](docs/TESTING.md)

</div>

![A hunt against two Gravios, with their health at the bottom left](web/public/screens/live/fight.webp)

## Play

1. Get an ISO of your own disc: USA, ULUS-10084, unmodified.
2. Open the [patcher](https://mhf1x.vercel.app/patcher/), choose the ISO and save the new one. Nothing is uploaded. Or let [MHX](docs/GUIDE.md#mhx-connect) do it.
3. Open the new ISO in PPSSPP and load your save **in the game**, not a savestate.
4. Press START and choose **MHF1X Options** to pick what you want to see.

Your save works with and without the mod. [If something goes wrong](docs/GUIDE.md#problems)

## What it adds

| | |
|---|---|
| ![SOS Flare Fired: hunters everywhere can see your call](web/public/screens/live/sos-fired.webp) | ![The quest board with a quest's paper](web/public/screens/live/quest-board.webp) |
| **[SOS flares](docs/GUIDE.md#sos-flares-and-quest-boards)**: call hunters from every world and server, also in the middle of a hunt | **Quest boards**: every open quest with its hunters and time left. X takes you there, also into a running one |
| ![A hit on Yian Kut-Ku shows 68, and 12 for its element](web/public/screens/live/damage.webp) | ![Weakness of Crimson Fatalis](web/public/screens/live/weakness.webp) |
| **[In a hunt](docs/GUIDE.md#in-a-hunt)**: monster health, breakable parts, ailments, damage numbers, sharpness | **[Drop list](docs/GUIDE.md#drop-list)**: every reward, drop and weakness with its real chance, at the quest counter |
| ![What a piece needs, and where to get the chosen material](web/public/screens/live/materials.webp) | ![The farm menu](web/public/screens/live/farm.webp) |
| **[At the smith](docs/GUIDE.md#materials-wishlist-and-armor-sets)**: where to get each material, a wishlist, and armor sets by skill | **[In town](docs/GUIDE.md#in-town)**: a farm in one press, bigger boxes, item sets, meal and Felyne skills |
| ![The servers that answer, with their hunters in each world](web/public/screens/live/servers.webp) | ![The Camera group of the options](web/public/screens/live/options-camera.webp) |
| **[Online](docs/GUIDE.md#online)**: servers, worlds and halls with who is there, ping, private worlds | **[Controls and camera](docs/GUIDE.md#controls-and-camera)**: input buffer, camera distance and angle, [60 FPS](docs/GUIDE.md#60-fps) |

Also the 19 event quests in English, treasure hunts offline, and [repairs of the game's own bugs](docs/GUIDE.md#bug-fixes). Almost
everything [can be switched off](docs/GUIDE.md#options).

**[MHX](docs/GUIDE.md#mhx-connect)**, the app for Android and Windows, patches the game, sets up PPSSPP, shows who is online and runs a server for your own network.

## Documents

| For players | For developers |
|---|---|
| [Guide](docs/GUIDE.md): everything the mod does | [Contributing](docs/CONTRIBUTING.md): the source, the build, the website, a release |
| [Testing](docs/TESTING.md): what is tested, and what comes next | [Debugging](docs/DEBUGGING.md): debug builds, and reading the running game |
| [Changelog](CHANGELOG.md): every version | [Technical notes](docs/SPEC.md): the game's addresses and structures |

| Folder | What is in it |
|---|---|
| `asm/` | the mod, in MIPS assembly |
| `scripts/` | the build, and the tools that read the game |
| `mhx/` | [MHX](mhx/README.md) for Android and Windows |
| `sos/` | the [service](sos/README.md) for SOS flares and quest boards |
| `web/` | the website with the patcher, and the pictures of the game on this page |

To build it, with Python 3.11 and [armips](https://github.com/Kingcom/armips) 0.11.0: `python scripts/build_patch.py your_game.iso`

## License

Made by [Alaa El-Daour](https://github.com/xalaad). MIT for the code, see [LICENSE](LICENSE). The game, its data, artwork and
music belong to Capcom. This project has nothing to do with Capcom, and contains no ISO: please don't ask for one.
