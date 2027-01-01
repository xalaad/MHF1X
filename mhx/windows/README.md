# MHX for Windows

The Windows program that plays Monster Hunter for the PSP together. How to use it:
[the main guide](../../README.md#mhx-connect). The phone has [its own](../android/README.md). Made by Aoratos.

    python mhx/windows/build.py                    output/MHX.exe, and web/public/download/MHX.zip for the website
    python mhx/windows/test.py EMPTY_FOLDER        tests it on a made-up PPSSPP; --online also asks the real servers, --wifi opens its own Wi-Fi for some seconds, --iso ORIGINAL makes, replaces and deletes games

It needs only what every Windows 10 and 11 has: .NET Framework 4.8 and its C# 5 compiler.

| File | What it does |
|---|---|
| `App.cs` | the start, the icon beside the clock, one program at a time |
| `Core.cs` | watches networks and servers, writes down who comes and goes, keeps the settings |
| `Games.cs` | the games, their halls, and what an ISO holds |
| `Networks.cs` | the PC's networks and the search in them |
| `Hotspot.cs` | the PC's own Wi-Fi, for when there is no network that the phones share |
| `Firewall.cs` | whether the Windows Firewall lets guests in, and the one click that changes it |
| `Sos.cs`, `Flares.cs` | SOS flares and running hunts from [the service](../../sos/README.md), their page and the message for a new one. Flares are fired only in the game |
| `Servers.cs` | public servers and their reports |
| `Host.cs` | the PC's own server |
| `Patch.cs` | makes the game with the mod from your own ISO and the patch of the website, replaces and deletes it |
| `Ppsspp.cs` | finds PPSSPP, changes its settings, starts the game |
| `Window.xaml`, `Window.cs`, `Look.cs` | the window, what it shows, and its patterns and sounds |
| `Pad.cs` | the controller |
| `Test.cs` | only in the test build |

The title pictures in `../shared/games/` belong to Capcom, and so does the artwork in the icon: `icon.ico` is made by `../shared/make_icon.py` from the game's own. The fonts are under
the SIL Open Font License, beside them in `../shared/fonts/`.
