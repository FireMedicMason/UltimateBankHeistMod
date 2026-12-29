# The Ultimate Bank Heist Mod 0.2.5-ALPHA

Changes since 0.2.4-ALPHA.

## Ghostline alarm bypass
- Nine new levels, for 18 in all. "Bypass levels to beat" can now be set up to 18 (still 3 by default).
- Within a run, each level is 10% of the starting speed faster than the one before, up to the ninth. Levels 10 to 18 stay at the ninth level's speed. Every new run starts at normal speed again.
- The wait between levels is now one second.
- The bypass is only offered inside a bank.
- Fixed the bypass being refused at some of the game's banks.

## Police
- Winning the bypass sends away the police at the bank and keeps them off until you leave.
- Witnesses inside the bank no longer call the police back; only someone outside who sees you can.
- 30 seconds after you leave, the police are now always sent to search the bank, without knowing who you are and without giving you stars. A turquoise circle on the map shows where, marked "Police are searching for suspects in the area."
- Going back into the bank after leaving now gets you two stars, without a new 30-second countdown. Police near the bank are cleared at that moment, so no officer there can identify you right away.
- New switch, "Going back into the bank after the robbery gets 2 stars" (on by default). Turn it off and going back in gives no stars: the 30 seconds keep counting as if you were still outside.
- Winning the bypass now ends the police heat (the red stars) too. This is done by a new plugin, `plugins\vault_drill_heat.asi`, which the installer adds and removes. It runs in the background with no menu. Restart the game after installing it.

## Installer
- VISE is no longer included in the download. The installer checks [VISE's GitHub](https://github.com/letilav0/VISE) for the newest release each time it opens.
- VISE is downloaded only when you choose to install, update or remove it, and the download is checked against GitHub's checksum.
- The VISE version shown is the newest one on GitHub, and folders with an older copy say so.
- Without internet you can still install the mod where VISE is already installed.
- LarpMoreBetter: VISE and the mod are now installed in the `bin` folder, where its launcher loads mods from. Close the launcher and the game first.
- Where VISE is already installed, "Mod only" is selected by default, and the VISE update question defaults to No.

## Updating
Close the game, unzip, run `install.cmd` and pick your runner folder. Your settings are kept.
