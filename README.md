# The Ultimate Bank Heist Mod
#   Author | FireMedicMason
# DO NOT REDISTRIBUTE WITHOUT CREDIT.

Drill open bank vault doors. Single player only as of now. Written for VISE and using VI (1.0.2.1)

## Install

Unzip everything, then double-click `install.cmd`. It searches your drives for runner folders, you pick one, and it
installs the mod there. The mod comes with the newest version of VISE: the installer gets the latest release from [VISE's GitHub](https://github.com/letilav0/VISE) and, if that folder does not have VISE, offers to install it first (needs internet; close the game before installing). A folder with an older VISE can be
updated to the newest release the same way (the installer asks when you pick such a folder), or you can install the mod only.
"Remove mod" takes out only Vault Drill. "Remove mod + VISE" also runs VISE's own uninstaller, after which VISE mods stop working, and asks whether to delete your plugins and scripts folders too (they go to the Recycle Bin, with every other mod and saved setting in them). Otherwise your own files and saved settings stay. Updating VISE keeps your mods, plugins and scripts. The window opens in dark mode; untick "Dark mode" for light. If the mod is already in that folder the button says Update: your settings are
kept, and any file it replaces is copied to `vault_drill_backup\` in the runner folder first.

By hand instead: copy the contents of `scripts\` into VISE's `scripts` folder, keeping the `lib` subfolder.

## Play

| Action | Keyboard | Controller |
|---|---|---|
| Start drilling, or buy at Yasmani's Smoke Shop | F | Y / Triangle |
| Left gauge (hold) | O | L2 |
| Right gauge (hold) | P | R2 |
| Stop | X | B / Circle |

First collect your drill at Yasmani's Smoke Shop (about x -1221, y 84), or take one for free with "Give me a drill
and charges" in the Vault Drill menu. If you have none, a message says so once after loading. You buy more
charges there. With "Drill vaults before Chapter 3" switched on in the menu, the drill and charges are at the
Fast Cash pawn shop instead. Eight bank vaults are mapped, and
other bank vault doors are found by model.

When a vault is cracked, step back about 5 feet; the door opens once you are clear.

Squeeze each trigger until its ring fills as far as the thin pink arc outside it (a key or button fills it
gradually while held). The drill only advances while both do. A level stays put for a few seconds, then glides to
a new one. A ring turns white when over its level, which builds heat. When the heat is full the gauges turn red
and shake: let go for a second before the warning ends, or the drill overheats, progress restarts and the alarm
may trip.

## Small banks

The small-bank vaults have no loot of their own. After you drill one, the mod places the game's own
cash bundles on the cart and in the deposit boxes (shoot a box open first). Picking them up and bagging them is
the game's doing: the mod shows no prompt for them and pays nothing.

How many deposit boxes have something in them is set in the VISE menu ("Vault Drill: Loot, Alarm and Distances",
85% by default), and so is the number of marked bill stacks on the cart (0 to 16, 8 by default). Both apply to vaults opened after the change. Big banks are not affected.

## Customise

- **In game:** open the VISE menu, then "Extensions & Custom Menus". The three "Vault Drill" pages hold every
  setting. Numbers have a + and a - button. If the pages are missing, pick "Refresh Script Menus".
- **In `scripts\lib\vault_drill_config.luau`:** the defaults, and the lists of models and cash props.

The mod pays nothing itself: the money is whatever the game has in the vault, and there is no cooldown on how long until you drill a different vault.

## Credits

Door and native names are from the Florinida Research Library by MK. The door-system takes inspiration from Bank Heist Mod (SIEMIPIER)
