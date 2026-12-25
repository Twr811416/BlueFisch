# BlueFisch

A Fisch macro for rod, spear and harpoon fishing. BlueFisch by 816, based on DeepFish BETA by Yato. MIT License.

DISCLAIMER : THIS PROJECT WAS ASSISTED USING GENERATIVE AI. I do not condone overreliance on AI, but this initially just started as a small project for me and people I wanted to have an easier time!

## Rod support

Most rods play with the normal steering, and many have been fished hundreds of times. Some are still being worked on:

- **Plays well:** Shady, Olympian Godbreaker, Volcanic, Plaguereaver, Sunken, Seraphic, Scavenger, Merlin's Staff, and most ordinary rods.
- **Still being improved** (watch a few fights before leaving it running): Fabulous Rod, Halibut Harpoon, Pinion's Aria, Onirifalx, Nate's Blade, Lullaby, Apollo's Sunshot.
- **Not supported yet** (special mechanics): D.R.E.D., Black Fairy, Rod of the Singularity.

When you equip a rod, BlueFisch says which of these it is (also listed in `Rod support.txt` in the download). A rod that doesn't play well? In BlueFisch, **About > Request a rod fix** - say which rod and what goes wrong. Requests decide what gets fixed next.

## Boss fish

Boss and hunt fish use the normal reeling bar, with attacks on top. They also reel much slower (80-95 %), so one fight can last several minutes. The figures below come from the community wikis and guides and vary a little between them.

| Fish | What it does in the minigame | How to win it |
|---|---|---|
| **Megalodon** (Megalodon Hunt, Ancient Isle) | A rampage takes about 25 % of your progress and shrinks the bar 15 % for 2 s. Moves erratically. Ancient Megalodon: 35 % and 25 %. | A rod that holds 50,000 kg or more (80,000 for Ancient), or Herculean / Invincible. Deep Coral bait (+50 resilience) calms it. |
| **Kraken** (Kraken Hunt, Atlantis) | Throws the bar to one side for about 1 s and costs about 8 % progress. Ancient Kraken: reels 95 % slower. | A rod that holds 100,000 kg (Kraken Rod) or an infinite one. |
| **Scylla** (Scylla Hunt) | Past half progress, a bite shrinks the bar 20 % for 9-15 s and takes 20-30 %. Reels 95 % slower. | 70,000 kg or more. Luck matters more than control. |
| **Bloop Fish** (Bloop Hunt, after Baby Bloops) | A red meter under the bar drains. When it empties, Line Breaker takes 40 %, shrinks the bar 30 % and throws it to one side for 3 s with the button doing nothing. | 500,000 kg or an infinite rod. Keep the fish steady so the meter drains slowly. |
| **Olympian Devil** (Wrath of Olympus, after all five statues) | Pulls the bar to one side like the Kraken, plus the attacks of the five Wrath of Olympus fish. Reels 80 % slower, the bar shrinks to a set size and rod passives are off. | A small bar. Pinion's Aria locks the fish to the bar, which beats the pull. |
| **Tidecrasher Archon** (Poseidon's Storm) | A trident falls on the bar after about 1 s of warning, and a blue orb hovers 2-3 s and then drops. Each hit costs progress. Afterwards a 60 s boss fight adds a tsunami that covers half the bar. | Move the bar out from under the warning. A low-control rod dodges more easily. |
| **Leviathans, Colossal Dragons, Phantom Megalodon** | Heavy fish (65,000-150,000 kg). The guides list no special attacks. | A rod that holds their weight. |

**What BlueFisch does:**

- A fight is played to the end while the fish is still moving, for up to 30 minutes. Before 2.8.0 it gave up at 5 minutes.
- A shrunk bar is followed as it shrinks and grows back.
- When the bar is thrown to the side and the button does nothing, BlueFisch waits it out. It then carries on.
- **Dodging marked attacks** (General > Dodge boss attacks, on by default, normal rods only). Many bosses mark the spot an attack will hit a moment before it lands: the Wyvern's red area with a !, the Legionnaire Lamprey's red area, the Kerauno Wyrm's blue ! and yellow area, the Styx Angler's beam warning, and the Tidecrasher Archon's trident. BlueFisch moves the bar out from under the mark, as near the fish as it can, and back once it has gone.
- Those fights don't count against the rod's learned steering, its self-tuning or the community tuning.

**Still to check against the real game:** the mark colours come from the wiki descriptions, not from pictures. With diagnostic data on Full, the first mark BlueFisch dodges sends one picture of the minigame, so the dodging can be checked. If it dodges something that isn't an attack, untick the box and press **F12**.

**Wiki figures for other special fights:**

| Fish | What it does |
|---|---|
| **Wyvern** | Every 5-15 s, a red area with a ! appears on the bar and the Wyvern dives onto it: -15 % progress and a smaller bar for a moment. Reels 90 % slower. |
| **Legionnaire Lamprey** | A red area, then a sword falls there about 2 s later. Also a sword that swings left or right after 1 s, arrows from both sides, and bites (-15 %, bar -8 % for 1.5 s; in a War Surge -25 % and -12 % for 2 s). Reels 90 % slower. |
| **Kerauno Wyrm** | A small blue ! where an electric orb dives 1 s later, and a yellow area (30 % of the bar) for a lightning strike 1 s later. Reels 81 % slower. |
| **Styx Angler** | A warning, then a purple beam 1 s later that takes a lot of progress. Reels 92 % slower. |
| **Helios Sunray** | A harp falls over the fish (10 % of the bar), and a glare. Reels 85-90 % slower. |
| **Profane Leviathan** | Past 30-50 % progress, a whip (up to 4 times) takes 35 % and shrinks the bar 70 % for 5 s. Reels 96 % slower. |
| **Colossal Ethereal Dragon** | A pulse adds 25 % progress, then takes 35 % about a second later, at most every 5.5 s. |
| **Phantom Megalodon** | A rampage takes 40 % and shrinks the bar 25 % for 2 s. |

The Flame Slasher's flames and the Tidecrasher Archon's tsunami aren't handled yet: there are no pictures of them.

## Install

1. **[Download BlueFisch.zip](https://github.com/Twr811416/BlueFisch/raw/main/BlueFisch.zip)**
2. Extract it anywhere, for example to `Documents`.
3. Double-click **BlueFisch.exe**.

That's it. You don't need to install AutoHotkey or anything else. On the first launch, BlueFisch adds itself to the desktop and the Start menu.

Every time BlueFisch starts, it checks this repo, updates itself and repairs any damaged files.

Each PC keeps its own settings and profiles in **Documents\BlueFisch**. They stay there if you delete, move or download the app folder again. To open that folder, right-click the BlueFisch tray icon and choose **Open settings folder**.

Already using BlueFisch? On its first start, BlueFisch copies the `Settings.ini` and `Profiles` from the app folder into Documents\BlueFisch.

## What you get

- **The panel** shows your recent catches, your best hour, the installed version, and a note when an update is ready.
- **The catch log:** every catch is saved to `Documents\BlueFisch\Logs\catches.csv`.
- **Stop limits:** stop after a number of minutes or catches (General tab).
- **Themes:** Blue, Midnight, Ocean and Ember (General tab).
- **The Logs tab** has two pages. *Lifetime stats* shows every number from your catch log: total catches, different fish, mutated catches, days fishing, today and the last 7 days, your best day, catches per method, time spent in minigames, total weight, catches by rarity, your most caught fish, top mutations and your heaviest catches. *All catches* lists every catch, newest first. You can search it, filter it by mutation (any, none or a specific one), rarity or method, and sort it by clicking a column.
- **Rod detection:** when rod fishing starts, BlueFisch reads your rod's hotbar slot (the Rod slot key) and splits off its enchantments, using `rods.txt` and `enchants.txt`. With **Special rod: Auto** (the default) it switches on that rod's mode, for example Pinions Aria. **Normal** always plays the rod as a normal rod, and picking a rod by name forces that mode. The panel shows the rod and its mode. Rod fishing only.
- **Self-tuning per rod:** each rod (read from the hotbar, or by bar width when it cannot be read) learns its own steering values with Twiddle, a standard trial-and-error tuning method: one value is nudged at a time, judged over 3 fights, with steps that grow after a win and shrink after a miss. Perfect cast also learns its release timing per rod from where the fill stops. **Logs > Rod tuning** charts what each rod has learned against your profile and its score over the last 40 fights, and gives you a share code. A rod seen for the first time starts from `rodpresets.txt` if it's listed there.
- **Help improve BlueFisch (opt-in):** one setting, **Send diagnostic data: Off / Basic / Full** (asked once, changeable in General). **Basic** sends a small anonymised report twice in the first few minutes, then every 10 minutes and when you stop: version, minutes, catches, per rod how fights went, counted problems and fish names missing from the list, screen size and the main settings, plus per fight the bar width and steering values, and crash reports. Everyone's fights are combined into **community tuning**: a rod you have never fished starts from the values that worked best for other players (that rod with your enchantments, else that rod, else rods with the same bar width), and your own self-tune carries on from there. Tray menu **Use community tuning for this rod** applies the newest values to a rod you already tuned. **Full** adds the last 150 log lines (names taken out) to reports about a problem (F12, stuck resets, unreadable rods, lost fights, appraiser stops), and a picture of just the minigame bar when a rod can't be played, so its colours can be learned. No Roblox name, files or chat; a random ID stands in for you, and a nickname is optional. **General > Help improve BlueFisch** changes the level and shows the last report. The receiver is a Google Sheet; see `tools/telemetry/README.md`.
- **Keys in Roblox:** F1 starts and stops fishing, F2 reloads, F3 stops and opens the BlueFisch window, F5 / F6 / F7 switch to Rod / Spear / Harpoon, F8 hides or shows the panel, and F12 saves a problem report. To quit, close the window or use the tray menu.
- **Spear prime mode:** BlueFisch plays each spear minigame you start yourself, then waits primed for your next strike until you press F1.
- **Auto-lower graphics** reads your graphics level from Roblox's settings file before lowering it, and puts it back when you stop.
- **The setup wizard** runs on first start. To run it again, use the tray menu or the General tab.

## It adapts by itself

- **Self-tuning per rod.** BlueFisch recognises each rod from your hotbar (or, if it cannot read it, by its bar width) and gives it its own steering values (Kp, Kd, Stopping Distance), saved in `Documents\BlueFisch\Tuning.ini`. Every fight is scored by how long the fish stays inside the bar. BlueFisch tries small changes and keeps them only if they score better. A new rod also relearns the minigame colours. This works with the Precision and Lines control modes. To start over, use **Reset learned tuning** in the tray menu.
- **Reading catch pop-ups.** After each catch, Windows' built-in text recognition reads the pop-up once, on your PC only. Fisch writes the fish name in its rarity colour and the mutation in its own colour, so BlueFisch reads the colours as well as the words. It then checks them against `mutations.txt` and `fish.txt` to fix misread letters and to look up the real rarity. Fisch's white text and bloom make single reads unreliable, so the pop-up is read up to four times, in colour and as an inverted high-contrast grey image (the usual fix for light text on bright backgrounds). BlueFisch keeps the read that best matches the fish list. A badly misread name snaps to the closest fish on the list. If Windows has no text-recognition language installed, this is skipped.
- **Catch alerts.** Open them with **Catch alerts** on the General tab or in the tray menu. Each rule names a mutation, a fish (or a rarity such as *Mythical*), and an optional minimum weight. Each field can be *Any*, and you can list several names with commas. When a rule matches, BlueFisch does whatever you ticked: a panel toast, a sound, a Windows notification, a Discord message (using the Webhook tab's address), or stopping the macro. Small misreads still match.

## If something goes wrong

- **F12** (in Roblox), or **Save problem report** in the tray menu, saves a screenshot, a log of what BlueFisch saw and did, and your settings to `Documents\BlueFisch\Reports`. Then it opens that folder. Send the folder to the maintainer. The webhook address is removed from the copy.
- If rod fishing is stuck on the same step for 4 minutes, BlueFisch resets itself. After 3 resets with no catch, it stops.
- If BlueFisch closes unexpectedly, it starts again and carries on fishing. This happens at most 3 times in 10 minutes.
- During your first rod fight each session, BlueFisch learns the exact minigame colours on your screen. You can turn this off in General.

## For the maintainer

- `BlueFisch.Main.ahk` is the macro. `BlueFisch.ahk` is the launcher.
- `rods.txt` (`Rod Name|Special mode`), `enchants.txt` (`Name|#RRGGBB`) and `rodpresets.txt` (`Rod Name|Kp|Kd|Stopping distance`) are plain lists too. Add good share codes (`BFT1|Rod|Kp|Kd|Sd`) to `rodpresets.txt` and publish them.
- `fish.txt`, `mutations.txt`, `rods.txt` and `enchants.txt` come from the Official Fisch Wiki (fischipedia.org, CC BY-NC-SA 4.0).
- `mutations.txt` (`Name|#RRGGBB|multiplier`) and `fish.txt` (`RARITY|Tier|#RRGGBB` lines, then `Fish Name|Tier`) are plain lists. Edit them and publish, and every PC gets the new lists on its next launch.
- `manifest.txt` lists each file's SHA-256 fingerprint, and every launch compares the local files against it.
- Before releasing, run `python tools/ahkcheck.py BlueFisch.Main.ahk` (and `BlueFisch.ahk`). It catches the errors that stop AutoHotkey v1 from loading the script: bad strings (quotes are escaped as `""`, never `\"`), characters that aren't allowed outside strings, unbalanced brackets, and calls to functions that don't exist. It exits with 1 when it finds any.
- To release a change, run `powershell -ExecutionPolicy Bypass -File tools\publish.ps1 -Version x.y.z`. Then push the changed files and `manifest.txt` together.
- `BlueFisch.exe` in the zip is AutoHotkey v1.1.37.02 (`AutoHotkeyU64.exe`), renamed. AutoHotkey is GPL v2; see `AutoHotkey-license.txt` in the zip.

## Two Accounts on one PC

Start button menu (the arrow next to Start) **Two Accounts**. Open Roblox twice (Fishstrap: turn
on multi-instance), one account in each, both in Fisch at a fishing spot, full screen (F11), and
press **Start ×2** (or the Start/Stop key in either window).

Roblox ignores clicks and keys sent to a window in the background, so one BlueFisch plays the two
windows in turn: a whole catch on one account (cast, bite, reel, catch pop-up), then it brings the
other window to the front (about a quarter of a second) and catches one there, and so on. A bite
that hasn't come within 20 s (Settings.ini `TwoAccountsMaxWait`) gives up that cast and switches
anyway. Each account keeps its own rod (read once from its hotbar) and gets the usual set-up
(graphics, zoom, camera) the first time it is played. Rod fishing only; the PC can't be used while
it runs. **Test two Roblox windows** (tray menu) checks a PC first.

## Watch and learn

Tray menu **Watch and learn (you play the fights)**: BlueFisch casts, shakes and reads catches as
usual, but leaves the fights to you while it records everything - the bar, the fish, the notes and
your mouse button. After each fight it shows your time on the fish next to its own average on that
rod. On Pinions Aria it measures how early you get under the notes you catch and uses that as its
departure margin (from 3 caught notes on). With community stats on, each watched fight goes to the
stats sheet's **Lessons** tab, so the steering can be tuned from how you play.
