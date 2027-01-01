# SOS service

One list of calls for help, for the game, MHX, the website and Discord. It runs on Cloudflare: a Worker answers, and one Durable Object keeps the list. This page is the contract. Whatever changes the meaning of a field gets a new version (`/v2`).

## A call

| Field | Value |
| --- | --- |
| `id` | 16 letters and digits, given by the service |
| `game` | `F1`. Later `F2`, `FU` and `P3`, the keys of MHX |
| `server` | The host name of a public server, as in `web/src/lib/servers.ts` |
| `hall` | The hall's group on the server: the world and two digits, for example `MHPSP003` |
| `quest` | The number of a quest of the Gathering Hall, or `null` for any |
| `rank` | `low`, `high`, `g` or `null` |
| `stage` | `hall`: the hunters wait before the quest. `quest`: they are in it already |
| `free` | Free places, 1 to 3 |
| `counted` | `true`: the game itself counts the free places and reports each change. `false`: the caller entered them |
| `name` | The hunter's name: letters, digits, spaces, `-` and `_`, 16 at most. Links are taken apart |
| `mod` | The caller's version of MHF1X, or `null` without the mod |
| `coming` | How many hunters said that they are on their way. Counted by the service |
| `since` | When the call was made, in milliseconds since 1970 |

Hunters fire a flare only in the game (`PUT /v1/flares`), so that it always stands for a real quest. The website and MHX only show them. `POST /v1/calls` is there for tests and for games without such a mod.

An app shows the quest's name from its own data, and must cope with fields it does not know.

## Addresses

At `https://sos.mhf1x.workers.dev`. The game uses `http://`, as it cannot encrypt; everything else uses `https://`.

| | |
| --- | --- |
| `GET /v1/calls?game=F1` | `{ at, calls }`, newest first. `game` may be left out |
| `GET /v1/live?game=F1` | WebSocket. First `{ type: "all", at, calls, hunts }`, then `{ type: "call", call }` for each new or changed call, and `{ type: "gone", id, why }`. `why` is `ended`, `silent` or `removed`. For the quests: `{ type: "hunt", hunt }` and `{ type: "hunt-over", id }`. Send only the text `ping`; the answer is `pong` |
| `GET /v1/hunts?game=F1` | `{ at, hunts }`: the quests that hunters have posted or are in, with or without a call for help. Each is `{ id, game, server, hall, mark, quest, hunters, size, names, stage, ends, since }`. `ends` is when its time is over, or `null` before they leave. `names` are the hunters whose names are known, the host first |
| `PUT /v1/hunts` | The game of the first hunter reports its quest: `{ game, server, hall, mark, by, quest, hunters, size, names, stage, left, keep }`, on each change and again and again. `keep` is how many seconds it stays without another report, 180 at most and if it is missing. `mark` is four signs, 0 to 9 and a to f, which tell the quests of a hall apart. `by` are four such signs of the game that reports. `left` is the time in seconds, only in the quest. `stage: "over"` takes it away, if nobody else reports it by then. When the first hunter leaves, the next one goes on with the same mark. `names` are the hunters, the host first; it may be shorter than `hunters` or missing. The game leaves out quests with a password, private halls, and everything if its player does not want to show quests. `locked` is true if the quest takes a password. Quests of private worlds (`Z` and a code of five) and locked ones never appear in `GET /v1/hunts`, on `/v1/live` or in the statistics, and cannot fire a flare. |
| `PUT /v1/flares` | From the game, by any hunter of a reported quest: `{ game, server, hall, mark, on, name, mod }`. `on: true` makes a call out of that quest, `false` ends it. It needs no key: the call follows the quest, with its free places and its stage, and ends when the quest is over, full or in its last 10 minutes. 404 `gone`: nobody reports such a quest yet |
| `GET /v1/board?game=F1&server=socom.cc&since=0` | Both lists as text for the game. The answer comes at once if something is newer than `since`, else with the next change or after 25 seconds. `V number` before the end is the next `since`. `S id server hall quest stage free counted age name,hunter,hunter` for each call, first who calls, then the hunters of its quest if they are known, 20 at most, those on that server first, with quest `0` for any and its age in seconds. `Q hall mark quest stage hunters size left hunter,hunter` for each quest on that server, 40 at most, with the seconds left, `0` before they leave. `stage` is `h` or `q`. A line with a dot is the end. With `server=-` there are only the calls, for games on a server that is not public. Quests of private worlds come last, with `Z*****` in place of the code, as in `Z*****03`. With `&world=ZABCDE` those of that world come first and with their hall: so the game checks a code. An address may ask for ten codes in ten minutes, after that it gets the list as without them. A capital letter for the stage means that the quest takes a password. |
| `POST /v1/calls` | JSON with the fields above, without `id`, `coming` and `since`. Answer 201: `{ call, key, until }`. Keep `key` secret: only it can change or end the call |
| `PUT /v1/calls/ID` | A sign of life: `{}`, or what changed: `{ "free": 1, "stage": "quest" }`, with `Authorization: Bearer KEY`. Answer: `{ call, until }` |
| `POST /v1/calls/ID/coming` | A hunter is on the way. Counts once for each address. Answer: `{ call }` |
| `GET /v1/stats` | `{ calls, answers, days, quests, servers }`: numbers only |
| `DELETE /v1/calls/ID` | Ends the call, with the same key |

Errors are `{ error, text }`: an app goes by `error`, and `text` is for people. Codes: `wrong-` and the field, `no-json`, `too-long`, `gone`, `blocked`, `too-many-open`, `too-often`, `full`, `failed`.

## How it is built

- `src/core.ts` is the part that every feature shares: the database and its numbered steps, senders and limits, messages to listeners, the alarm, the daily numbers. It knows nothing about quests.
- `src/features/` has one module each: `flares.ts`, `hunts.ts`, `numbers.ts`.
- `src/rules.ts` says what a message may contain, and which games there are. `src/index.ts` has the addresses.

A new feature is a class with `name` and `steps` in `features/`, one `use` line in `board.ts`, and its addresses in `index.ts`. If it wants, it says what ends (`expire`, `next`), what a new listener has to know (`all`), and what goes when a sender is blocked (`forget`). `steps` make and change its tables: each runs once, on databases that are online already too. Add new ones at the end and never change old ones. A new game is one line in `GAMES` in `rules.ts`.

## Rules

- A caller gives a sign of life every minute. After 3 minutes of silence the call ends by itself, and after an hour in any case.
- When all places are taken, the app ends the call.
- Only public servers and open worlds. Private worlds and servers in someone's own network are refused.
- From one address: 3 open calls, 4 reported quests, 6 new ones in ten minutes, 12 connections, and about 120 questions a minute. 500 open calls in all.
- Addresses are never given out or kept. To count calls, the list keeps a mark made from the address with a secret that never leaves it. It is deleted when the call is over and ten minutes have passed since it was made, or at the end of a block.
- An ended call is deleted at once. What stays are numbers: calls and answers by day, and calls by quest and server.
- After a lost connection an app waits before it tries again, longer each time, with some chance in it, and shows the old list as old.

## For the owner

`DELETE /v1/calls/ID` with the owner's key removes any call, and `?block=24` keeps its sender out for 24 hours. The key is the secret `ADMIN_KEY`, never a file here.

## Try it

```
npm install
npm run check
npm test
npm run dev
```

`node test/crowd.mjs EMPTY_FOLDER` tries it with 400 listeners and 200 calls at once, and a restart (Windows).
