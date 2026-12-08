# kotor1-qol-patches

Linux and Steam Deck installer for a small set of Knights of the Old Republic bugfixes and quality-of-life mods. It is meant to be run on a **vanilla Steam KOTOR 1 install**, before [KMRP](https://deadlystream.com/files/file/3096-kmrp-kotor-modern-restoration-patch/).

The same list is for a desktop and a Steam Deck. Use the English game. K1CP and Logical Datapads edit English text.

## Disclaimer

This repository contains the installer scripts only: `install-qol.sh` and `uninstall-qol.sh`. No mods, no HoloPatcher build, and no game files are included.

You download [HoloPatcher](https://deadlystream.com/files/file/2243-holopatcher/) and every mod yourself from [Deadly Stream](https://deadlystream.com/). Deadly Stream requires a free account. This project does not redistribute those files. Don't worry though, the script creates helper files on what to download where.

This project is not formally associated with [KMRP](https://deadlystream.com/files/file/3096-kmrp-kotor-modern-restoration-patch/) or with the authors of the mods it installs. KMRP, K1CP, HoloPatcher, and the other mods linked below are separate projects with their own authors and licenses.

## What you need to download

1. The Linux build of [HoloPatcher](https://deadlystream.com/files/file/2243-holopatcher/). Save the zip in this folder as `HoloPatcher Linux.zip`. The installer reads that filename.
2. Each mod in the table below. `./install-qol.sh prepare` creates `mods/<name>/` and a `DOWNLOAD.txt` with the Deadly Stream page. Put one `.zip`, `.7z`, or `.rar` in each folder.

The script does not download HoloPatcher or those mods. If `mods/k1cp-hotfix` is empty, it does download two files from the [K1CP repository](https://github.com/KOTORCommunityPatches/K1_Community_Patch): `plc_starmap.mdl` and `plc_starmap.mdx`. The copies inside the Deadly Stream K1CP archive crash under Proton when you leave an area that has a star map. That download needs `curl` and a network connection. A zip in `mods/k1cp-hotfix` is used instead when it contains those two files.

KMRP is separate. Get [KMRP](https://deadlystream.com/files/file/3096-kmrp-kotor-modern-restoration-patch/) and keep that installer. This repo does not include it.
You might also want to use [Gear Lever](https://github.com/mijorus/gearlever) for the KMRP appImage and others you may also be managing on your system. Gear Lever gives you a nice util for consolidating and updating all of your standalone appImages in one place. I highly recommend.

## Install on a vanilla game, then KMRP

Start from a vanilla Steam copy of KOTOR 1. These scripts patch that copy. KMRP goes on last.

If KMRP is already applied:

1. Keep the KMRP installer. Do not uninstall it.
2. Open it and press **Restore Original**.
3. Run this installer.
4. Open KMRP again and press **Start Patching**.
5. Start a new game. Saves from before these mods miss the new dialogue and scripts.

The script refuses to patch while `patches/kmrp.dll` is in the game folder, or while `kpm_install_state.json` still lists KMRP. Press **Restore Original**, then run `install`. You do not pass a flag to remove KMRP.

`--kmrp-restored` only means "I already pressed Restore Original." After that button has worked, `install` and `install --kmrp-restored` do the same thing. If KMRP is still applied, the flag does not bypass the check. The script stops either way.

The script looks for `swkotor.exe` in the Steam library folders, including the Deck internal drive and a microSD. Set `GAME_DIR` to the folder that contains `swkotor.exe` if it is somewhere else.

KMRP already covers resolution, menus, text size, the HUD, the controller, high FPS, modern GPU lighting, HD item icons, party portraits, map notes, and marked empty containers. This installer does not touch `swkotor.exe` and does not install any of that again.

## Mods

| Folder | Mod | Required |
|---|---|---|
| `mods/jc-minor-fixes` | [JC's Minor Fixes 1.1](https://deadlystream.com/files/file/1333-jcs-minor-fixes-for-k1/) | yes |
| `mods/k1cp` | [KOTOR 1 Community Patch 1.10.1](https://deadlystream.com/files/file/1258-kotor-1-community-patch/) | yes |
| `mods/ebon-hawk-camera` | [Ebon Hawk Camera Replacement 1.1](https://deadlystream.com/files/file/827-ebon-hawk-camera-replacement/) | yes |
| `mods/security-spikes` | [JC's Security Spikes for K1 1.2.2](https://deadlystream.com/files/file/1439-jcs-security-spikes-for-k1/) | yes |
| `mods/logical-datapads` | [Logical Datapads 1.0.0](https://deadlystream.com/files/file/2008-logical-datapads/) | yes |
| `mods/kudos-pazaak` | [Kudos Pazaak Counter Overflow Fix 1.0](https://deadlystream.com/files/file/3045-kudos-pazaak-counter-overflow-fix/) | yes |
| `mods/npc-alignment` | [NPC Alignment Fix 1.1](https://deadlystream.com/files/file/1866-npc-alignment-fix/) | yes |
| `mods/balanced-pazaak` | [Balanced Pazaak 1.0](https://deadlystream.com/files/file/1270-balanced-pazaak/) | only with `--with-gameplay` |
| `mods/repair-stun` | [Repair Affects Stun Droid 1.0.1](https://deadlystream.com/files/file/2502-repair-affects-stun-droid-k1/) | only with `--with-gameplay` |
| `mods/k1cp-hotfix` | Optional local copy of the star-map model | no |

Download K1CP **1.10.1**, not 1.10.0.

JC's Minor Fixes is installed before K1CP. The script copies Straight Fixes, Aesthetic Improvements, and the "things what bother me" files, and skips the Sith uniform models. It skips the Resolution Fixes folder because KMRP owns resolution, and the Bug Fixes folder because K1CP already installs those.

Security Spikes uses the **Usable Spikes** option. Spikes do nothing on the PC port without it.

NPC Alignment Fix goes in last so later mods do not overwrite it.

`--with-gameplay` also installs Balanced Pazaak (opponent decks drop one tier) and Repair Affects Stun Droid (those powers scale with Repair). Both change balance.

## Commands

```bash
./install-qol.sh prepare
./install-qol.sh check
./install-qol.sh install
```

Add the gameplay pair:

```bash
./install-qol.sh install --with-gameplay
```

`check` only prints which archives are present. `install` extracts HoloPatcher from `HoloPatcher Linux.zip` into `.work/` and patches the game.

After it finishes:

1. Launch the KMRP 1.6 installer and press **Start Patching**.
2. In Steam, set KOTOR's controller layout to **Gamepad**. A mouse layout gives the game no controller.
3. Cap the game at 60 FPS. KMRP's high-FPS option can stay on. 60 avoids the old animation bugs.
4. Start a new game.

## What to leave out

KMRP already includes these. Installing them again fights the patch:

- UniWS, or any replacement `swkotor.exe`
- High Resolution Menus, HD UI menu packs, widescreen fade fixes, font-size mods
- High FPS Fixes, K1 Modern Driver Compatibility, the HD icon pack, party portraits, map-note corrections, marked empty containers

KOTOR 1 Restoration (K1R) is incompatible with K1CP.

These model mods crash on Linux or on the Deck. This installer does not add them:

- Vision Enhancement crashes on Steam Deck.
- Unique Sith Governor and Movie-Style Endgame Holograms crash on Linux and Mac.

Skip the old Korriban Academy Workbench. It edits Master Uthar's dialogue, and K1CP edits that dialogue too.

## Steam Deck

Use Desktop Mode. Copy this folder to the Deck, or run `prepare` there and download the same zips into `mods/`. Download the Linux HoloPatcher zip there as well.

```bash
./install-qol.sh check
./install-qol.sh install
```

The script finds `swkotor` under `~/.local/share/Steam` or on the microSD. If both copies exist and you want the card, point at it:

```bash
GAME_DIR="/run/media/mmcblk0p1/steamapps/common/swkotor" ./install-qol.sh install
```

Then:

1. Run the KMRP 1.6 installer and press **Start Patching**. If you use the AppImage and it will not start on SteamOS, run it with `--appimage-extract-and-run`.
2. Set the Steam controller layout to **Gamepad**. KMRP draws Steam Deck button prompts.
3. Cap FPS at 60. The LCD Deck is already 60 Hz. On an OLED Deck, set 60 in the performance menu.
4. Use a stable Proton or Proton-GE. Proton Experimental has drawn KMRP's menu as a tiny block in the corner of the Deck screen.
5. Start a new game.

A cutscene that dumps you back to the menu is Proton handing off to the movie player. Rename the `movies` folder to `movies1` to get past that spot, then rename it back when you want movies again.

## Uninstall

Press **Restore Original** in the KMRP installer first. The script stops if `patches/kmrp.dll` is still in the game folder, or if `kpm_install_state.json` still lists KMRP. It does not remove the KMRP installer.

```bash
./uninstall-qol.sh
./uninstall-qol.sh --yes
```

The first command only prints the plan. Nothing is deleted. `--yes` does the reset.

With `--yes` the script:

- Empties `Override`.
- Puts back the `swkotor.ini` KMRP saved before it edited that file.
- Removes `K1DriverCompat.ini` and the `KMRP` folder inside the game directory. Those are leftovers from KMRP. The KMRP installer itself stays installed.
- Leaves saves and movies alone.
- Asks Steam to verify app 32370.

That Steam check is what puts `modules`, `dialog.tlk`, lips, and the stream audio folders back. The files under `.work` are from the last patcher run. They are not a vanilla copy of the Steam depot.

Wait until Steam finishes the check before you launch the game. If the `steam` command is not found, start the check yourself: Knights of the Old Republic → Properties → Installed Files → Verify integrity of game files.

`GAME_DIR` works the same way as in the installer. On a Deck, point it at the copy you patched if you have the game on both the internal drive and the microSD.

## If HoloPatcher rejects a mod

Security Spikes 1.2.2 needs a current HoloPatcher. The 1.2.13 Linux build reports that no mod was chosen for that archive. Download a current Linux build from the [HoloPatcher page](https://deadlystream.com/files/file/2243-holopatcher/), replace `HoloPatcher Linux.zip`, delete `.work/HoloPatcher`, and run `install` again.

## License

The scripts in this repository are under the [MIT license](LICENSE). The mods, HoloPatcher, and KMRP are not covered by that license. Follow each author's terms on Deadly Stream.
