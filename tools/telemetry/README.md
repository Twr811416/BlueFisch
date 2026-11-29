# BlueFisch community stats

Players who say yes send a small anonymous report every 30 minutes of fishing and when they stop.
The reports land in a Google Sheet that only you can open, and its **Dashboard** sheet sums them up:
active players, hours fished, most used rods and how their fights end, problems by version, fish
names the pop-up reader saw that are missing from `fish.txt`, players and versions in use.

## What a report holds

Version, minutes, minigames per method, pop-ups read; per rod: name, enchantments, special mode,
fights, average time on the fish, how fights ended; counted problems (stuck resets, Perfect cast
time-outs, rods or pop-ups not read, fish not in the list) and up to 15 unlisted fish names; rarity
counts; Windows version, screen size, DPI, Roblox window size; control mode, special rod, cast mode,
pop-up reading, self-tune, theme. Plus a random install ID and, if the player typed one, a nickname.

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
accepts only well-formed reports up to 20 KB, at most 6 per install ID per 10 minutes, and keeps
every value short. If you ever change `Code.gs`, use **Deploy > Manage deployments > Edit > New
version** so the URL stays the same.
