# MHX Connect

Plays Monster Hunter for the PSP together, on Windows and Android. Each app works alone and needs no other device.
How to use them: [the main guide](../README.md#mhx-connect). Made by Aoratos.

| Folder | What is in it | Build | Test |
|---|---|---|---|
| [`windows/`](windows/README.md) | the Windows program, C# and WPF | `python mhx/windows/build.py` | `python mhx/windows/test.py EMPTY_FOLDER` |
| [`android/`](android/README.md) | the Android app, Java and one HTML page | `python mhx/android/build.py` | `python mhx/android/test.py [ISO]` |
| `shared/` | the fonts, the title pictures and the icon's script, for both | | |

`quests.py` takes the quests' names for both from the website. `relay_test.py` tries the servers with made-up devices, and
`sos_local.py` is a small SOS service on this PC for the tests.

The builds go to `output/`, and to `web/public/download/` for the website. The title pictures belong to Capcom, the
fonts are under the SIL Open Font License beside them.
