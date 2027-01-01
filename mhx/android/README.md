# MHX for Android

Plays Monster Hunter for the PSP together, alone on the phone: no PC needed. How to use it:
[the main guide](../../README.md#mhx-connect). Made by Aoratos.

    python mhx/android/build.py            output/MHX.apk, and web/public/download/MHX.apk for the website
    python mhx/android/test.py [ISO]       tests all that needs no phone on this PC, with the original ISO also making, replacing and deleting games; --online also asks the real servers

It needs the Android SDK (platform 36, build tools 36.1.0) and Java 17 or newer, and no Gradle or libraries.

| File | What it does |
|---|---|
| `MainActivity.java` | the window, a page that comes with the app and loads nothing from the internet |
| `assets/index.html` | what it shows |
| `Core.java` | the hunter, the games, the servers, and Play |
| `Files.java`, `Ini.java`, `Disc.java` | the folders you opened, PPSSPP's settings, and what an ISO, CSO or CHD holds |
| `Patch.java` | makes the game with the mod from your own ISO and the patch of the website; `Files.java` puts it in its place |
| `test/fake/` | a made-up Android with folders on this PC, for the tests |
| `Server.java`, `Net.java`, `Game.java`, `Json.java` | public servers and their reports, the search in your network, the games and halls |
| `Sos.java`, `FlareService.java` | SOS flares and running hunts from [the service](../../sos/README.md), and the message for a new one while MHX is closed. Flares are fired only in the game |
| `Host.java`, `HostService.java` | the phone's own server, which goes on while you play |

The first build makes a key in `keys/`, which is not in the repository. Android installs an update only if it is signed
with the same key.
