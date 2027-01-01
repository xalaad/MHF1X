# Debugging

How to see what the game and the mod do while they run. You need [the build](CONTRIBUTING.md#building) to work first, and PPSSPP on
a computer.

| I want to | Use |
|---|---|
| see movements, attacks and dodges on the screen | [a debug build](#1-a-debug-build) |
| read health, positions or a variable of the running game | [`scripts/live.py`](#2-read-the-running-game) |
| stop in a function and look at its registers | [PPSSPP's debugger](#3-stop-in-the-code) |
| study a whole hunt afterwards | [the log](#4-the-log) |

## 1. A debug build

    python scripts/build_patch.py your_game.iso --debug

| It makes in `output/` | |
|---|---|
| `MHF1X_debug.iso` | the game to play |
| `MHF1X_debug.sym` | the address of every label of this build, for `live.py` |

It leaves the website's patch alone, and nothing of it is in a normal build: everything stands between `.if DEBUG_BUILD` and `.endif`.
**Never release one.** Load your save in the game: a savestate brings back the code it was made with.

In the game: MHF1X Options, System, **Movement Table**: Off, Table, or Table and log. In a quest you then see your last
movements on the left, and those of the nearest large monster on the right.

| You see | It means |
|---|---|
| `0.28   28    32  2-7` | kind and number of the action, movement, its frames, and in which of them you are safe |
| the same on the right | there, the last part says in which frames the attack can hit |
| green, red | now: you are safe, or its attack can hit |
| `Roll`, `Dodge 2`, `Dodge 3` | which of the game's three dodges it was |
| `THROUGH` | an attack touched you while a dodge kept you safe. The game's own test for hits decides that |
| `HIT 31` | it got you, and the health you lost |
| `60 FPS: 91 ms, whole 107, x27` | from the button to the first picture of a dodge and to the finished one, average of 27 |

With 60 FPS on, the table counts 60 frames a second. The delay starts when the PSP looks at the buttons: controller,
computer and screen come on top.

More switches, which can be used together:

| Switch | What it does |
|---|---|
| `--check` | only assembles, without an ISO. Also as `--check --debug` |
| `--test-memory` | fills the free part of the extra memory with a pattern and looks through it again and again, to find out if the game or the system writes there |
| `--sos-here` | talks to an [SOS service](../sos/README.md) on this computer instead of the real one |
| `--unmodified` | the game without the mod, to see if a fault is its own |
| `--out NAME` | another name for the files |

## 2. Read the running game

Once, in PPSSPP: **Settings, Tools, Developer tools, Allow remote debugger**. It works with every build, also with the original game.
Start the game, then:

    python scripts/live.py

It shows the money in town, and in a quest the time left, the hunter and every monster with its health, action, movement and place.
It prints again whenever something changes. Ctrl+C ends it.

| Command | What it shows |
|---|---|
| `live.py --once` | the overview once |
| `live.py read "[SAVE_PTR]+SAVE_MONEY" s32` | one value |
| `live.py read MONSTER_LIST u32 20` | 20 values in a row |
| `live.py watch "[QUEST_PTR]+QUEST_PHASE" u8` | the value and the time, each time it changes |
| `live.py code MoneyHook 20` | 20 instructions, as they are in memory now |

- A **place** is an address, a name from [`asm/game.asm`](../asm/game.asm), a label of the mod, or a sum of them. `[ ]` follows a pointer.
- The **kinds** are `u8 s8 u16 s16 u32 s32 float text hex`.
- Labels come from the newest `.sym` file in `output/`: it has to be the one of the build that runs, or give it with `--sym`.
- On Windows it finds PPSSPP by itself. Elsewhere give its port with `--port`; PPSSPP keeps it as `RemoteISOPort` in `ppsspp.ini`.

It only reads, so it cannot harm a save. Addresses from `0x098D4F80` on belong to overlays: what is there in town is something
else than in a quest. That is why a monster's address means nothing before the quest has begun.

## 3. Stop in the code

PPSSPP for Windows has a debugger in its Debug menu: the disassembly (Ctrl+D) and the memory (Ctrl+M).

1. Look up the label in `MHF1X_debug.sym`, or the address in `asm/game.asm`.
2. Go to it in the disassembly and set a breakpoint.
3. When the game stops there, compare the registers with what the comment above the function says it takes.

For "who changes this value?", set a breakpoint on the memory itself, for writing. Hooks are listed in `asm/main.asm`, the structures
in [SPEC.md](SPEC.md), section 4.

## 4. The log

With **Movement Table** on **Table and log**, the game writes `PSP/SAVEDATA/MHF1XLOG.CSV` on the memory stick, one line for each movement of yours and of every monster in
the area, always in steps of the game's logic (30 a second). Its first line names the columns. For a summary:

    python scripts/read_log.py path/to/PSP/SAVEDATA/MHF1XLOG.CSV

**All movements** of the hunter and the monsters, with their lengths, from your own ISO: `python scripts/motions.py`.
They are game data: don't publish them.

## Faults and where to look

| What you see | Look at |
|---|---|
| The mod or a change is not there | an old savestate was loaded. Load the save in the game |
| A crash only with 60 FPS on | a register that was lost in a hook of `smooth.asm` |
| A crash when a screen opens | its code is read from the disc: both caches have to be cleaned after that, see `OpenScreens` in `smith.asm` |
| A value is right in town and wrong in a quest | the address belongs to an overlay |
| An address from `0x098D4F80` on reads as zeros | its overlay is not loaded yet |
| Texts disappear | more than 128 of them in one layer |
| A monster or hunter differs between two games | `UNIT_MINE` and `UNIT_LEADER` with `live.py`, once on each PC |

## Adding to the debug code

- It is in the extra memory. Call it from elsewhere only through a small function that looks at `ExtraState` first, like
  `DebugTick` in `dodge.asm`.
- Look at every register the code around your call still needs, `a0` to `a3` too. A lost `a0` before `SmoothCollect`
  crashed a debug build, and only with 60 FPS on.
- Some of it runs in interrupts (`DebugEvent`): no files and no drawing there.

## Reporting

Say the version of the mod and of PPSSPP, what you did, what you saw and what should have happened, and add the lines of `live.py` or
of the log. Never attach an ISO, a save, a savestate or a memory dump: they contain the game.
