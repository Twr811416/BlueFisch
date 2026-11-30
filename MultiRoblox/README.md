# MultiRoblox

One click to run several Roblox windows at once.

## Use

1. Download **MultiRoblox.cmd** (right-click **Raw** > *Save link as*).
2. Double-click it and click **Yes** on the administrator prompt.
3. Start Roblox as many times as you like. Each new window is unlocked within a couple of seconds.
4. Close the MultiRoblox window when you're done. Your Roblox windows stay open.

## What it does

Roblox allows only one copy by holding a named object called `ROBLOX_singletonEvent` (older versions: `ROBLOX_singletonMutex`). A second copy sees it and closes itself.

MultiRoblox finds every running `RobloxPlayerBeta.exe` and closes that one handle inside it. It's the same thing you'd do by hand in Process Explorer or System Informer (*Find handle* > *Close*). It doesn't end any process. Roblox keeps running, and nothing is installed or downloaded.

It needs administrator rights because it reaches into another program's handles.

## If it says "Cannot open Roblox process"

Run it as administrator. If it still fails, your anti-virus may be blocking it. Allow `MultiRoblox.cmd`, or use Process Explorer by hand.
