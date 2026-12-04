# BlueFisch community stats

Players who say yes send a small anonymous report twice in the first few minutes of fishing (so a
rod that does not work shows up before the player gives up), then every 10 minutes and when they stop.
The reports land in a Google Sheet that only you can open, and its **Dashboard** sheet sums them up:
active players, hours fished, most used rods and how their fights end, problems by version, fish
names the pop-up reader saw that are missing from `fish.txt`, players and versions in use.

## What a report holds

Version, minutes, minigames per method, pop-ups read; per rod: name, enchantments, special mode,
fights, average time on the fish, how fights ended; counted problems (stuck resets, Perfect cast
time-outs, rods or pop-ups not read, fish not in the list) and up to 15 unlisted fish names; rarity
counts; Windows version, screen size, DPI, Roblox window size; control mode, special rod, cast mode,
pop-up reading, self-tune, theme. Plus a random install ID and, if the player typed one, a nickname.

Plus one short line per fight: rod, enchantments, special mode, control mode, bar width (% of the
track), the steering values used (Kp, Kd, stopping distance), time on the fish, caught or not, how
it ended, seconds. These go to the **Fights** tab and feed the community tuning below.

Plus crash reports: a script error, or a run that did not close normally, sends the error and the
last 40-60 log lines to the **Crashes** tab.

Plus, only for players who set **Send diagnostic data** to **Full**: with F12, a
stuck reset, a rod it can't read, a lost fight or an auto-appraiser stop, the last 150 log lines
(name tags and other players' names in catch messages taken out; at most 8 a session) go to the
**Reports** tab.

Plus the recording of a lost fight (bar, fish and note positions; at most 5 a session), saved in a "BlueFisch fights" folder in your Drive and linked from the **Lost fights** tab.

No Roblox name, screenshots, files, chat or IP address. Each player can see the last report in
`Documents\BlueFisch\Logs\telemetry-last.json` and switch it off in **General > Help improve BlueFisch**.

## Setting it up (about 5 minutes, free)

1. Open <https://sheets.new> (a new Google Sheet) and name it, for example *BlueFisch stats*.
2. **Extensions > Apps Script**. Delete what is there, paste all of `Code.gs`, press **Save**.
3. In the function list at the top pick **setup** and press **Run**. Allow the access it asks for
   (it only touches this one spreadsheet). The sheets and the Dashboard appear.
4. **Deploy > New deployment**, gear icon **> Web app**.
   *Execute as:* **Me**. *Who has access:* **Anyone**. Press **Deploy** and copy the **Web app URL**
   (it ends in `/exec`).
5. Put that URL on the second line of `telemetry.txt` in the repository and publish (or send it to
   whoever publishes). From the next update, players are asked once whether to share.

"Anyone" only means anyone can *send* to it; the spreadsheet itself stays private. The script
accepts only well-formed reports up to 40 KB, at most 10 per install ID per 10 minutes, and keeps
every value short. If you ever change `Code.gs`, use **Deploy > Manage deployments > Edit > New
version** so the URL stays the same.

## Community tuning

Every 30 minutes `aggregate()` (a trigger that `setup()` adds) reads the last 30 days of the **Fights**
tab and writes the **Community tuning** tab:

- each rod with its enchantments, each rod with any enchantments (`*`), and normal rods by bar
  width in 5% steps, each per control mode;
- a group counts once **3 players** and **30 fights** are in it;
- its Kp, Kd and stopping distance are the medians of its best quarter of fights (caught fights
  first, then time on the fish), so one lucky or broken setup cannot decide it.

BlueFisch checks that tab every 30 minutes (`…/exec?q=tune`, only for players with sharing on). A rod
a player has never fished before starts from it: rod + enchantments first, then the rod, then
rods with the same bar width; then the player's own self-tune carries on from there. Rods they
already tuned keep their own values. Bar width beats enchantment names on purpose: bait, potions
and Random Rod's rerolls change the bar too.

## Updating the script

1. **Extensions > Apps Script**, replace everything with the new `Code.gs`, **Save**.
2. Run **setup** once (it adds the new tabs and the 30-minute trigger; allow the new access it asks
   for - it now also needs to run on a timer).
3. **Deploy > Manage deployments**, the pencil on your web app, **Version: New version**, **Deploy**.
   The URL stays the same, so `telemetry.txt` does not change.

## Reading the sheet from outside (for whoever fixes BlueFisch)

`setup()` makes a read key and writes it, with a ready link, on the **Access** tab. With it:

- `…/exec?q=dump&key=KEY` lists every tab with its row count;
- `…/exec?q=dump&key=KEY&tab=Reports&n=5` gives the newest 5 rows of a tab (at most 500), tab separated.

Without the key it answers `no`. To change the key: **Project Settings > Script properties**,
delete `readKey`, run **setup** again.

## Rod colours from pictures (vision AI)

Players who set **Send diagnostic data** to **Full** send a crop of just
the minigame strip when BlueFisch can't play a rod. It lands in a **BlueFisch shots** Drive folder and
on the **Shots** tab. To have the colours worked out automatically:

1. Get a free API key at <https://aistudio.google.com/apikey>.
2. **Apps Script > Project Settings > Script properties > Add script property**: `geminiKey` = the key.
   The script picks the newest Flash model the key can use by itself, and picks again when Google
   retires one. (Optional: `geminiModel` forces a model by name.)

To check the key works: in the Apps Script editor pick **testVision** in the function list and press
**Run**. It draws a made-up minigame strip (red bar, yellow fish line, grey track), asks Gemini about it
and shows what came back (also under **Executions**). "Gemini works" with colours close to the ones
it lists means it's set up; otherwise it shows Gemini's error (for example a wrong key). Nothing is written to the sheet.

Each picture is then described by Gemini; the bar and fish colours go back to the player's BlueFisch,
which checks them against the picture before using them, and onto the **Rod colours** tab, which the
community file shares with everyone. The key stays in the script; the app never sees it. With
the read key, `…/exec?q=shot&key=KEY&id=FILEID` returns a picture (base64) for whoever fixes BlueFisch.
