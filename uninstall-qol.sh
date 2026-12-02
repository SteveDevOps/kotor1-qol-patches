#!/usr/bin/env bash
# Put the Steam copy of KOTOR 1 back to the files Steam installed.
#
# Run this only after KMRP's Restore Original. The AppImage stays installed.
# This script does not uninstall Gear Lever or the KMRP AppImage.
#
# Files under .work are the last patcher run, not a vanilla copy of the
# Steam depot. Steam's file check restores modules, dialog.tlk, lips, and
# the stream audio folders.
#
# Usage:
#   ./uninstall-qol.sh
#   ./uninstall-qol.sh --yes
#
# GAME_DIR overrides game detection, same as install-qol.sh.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GAME="${GAME_DIR:-}"
YES=0
APPID=32370

die() { printf 'error: %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<EOF
Usage: uninstall-qol.sh [--yes]

Clears this installer's files after KMRP Restore Original, then asks Steam
to verify app $APPID so modules, dialog.tlk, and audio match the Steam depot.

  --yes    Do the reset. Without this flag the script only prints the plan.

Environment:
  GAME_DIR   Folder that contains swkotor.exe.

Saves and movies are left in place. Let Steam finish the file check before
you launch the game.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --yes) YES=1 ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown argument: $1" ;;
  esac
  shift
done

detect_game() {
  local -a candidates=()
  local vdf path c
  if [[ -n "${GAME_DIR:-}" ]]; then
    candidates+=("$GAME_DIR")
  fi
  candidates+=(
    "$HOME/.local/share/Steam/steamapps/common/swkotor"
    "$HOME/.steam/steam/steamapps/common/swkotor"
    "$HOME/.steam/root/steamapps/common/swkotor"
    "/home/deck/.local/share/Steam/steamapps/common/swkotor"
    "/run/media/mmcblk0p1/steamapps/common/swkotor"
  )
  for vdf in \
    "$HOME/.local/share/Steam/steamapps/libraryfolders.vdf" \
    "$HOME/.steam/steam/steamapps/libraryfolders.vdf" \
    "$HOME/.steam/root/steamapps/libraryfolders.vdf" \
    "/home/deck/.local/share/Steam/steamapps/libraryfolders.vdf"
  do
    [[ -f "$vdf" ]] || continue
    while IFS= read -r path; do
      path="${path//\\/}"
      candidates+=("$path/steamapps/common/swkotor")
    done < <(grep -oE '"path"[[:space:]]+"[^"]+"' "$vdf" | sed -E 's/.*"path"[[:space:]]+"([^"]+)".*/\1/')
  done
  for c in "${candidates[@]}"; do
    if [[ -f "$c/swkotor.exe" ]]; then
      GAME="$c"
      return 0
    fi
  done
  return 1
}

kmrp_still_applied() {
  [[ -f "$GAME/patches/kmrp.dll" ]] && return 0
  [[ -f "$GAME/kpm_install_state.json" ]] && grep -q '"kmrp"' "$GAME/kpm_install_state.json" && return 0
  return 1
}

detect_game || die "swkotor.exe not found. Set GAME_DIR to the folder that contains it."
[[ -f "$GAME/dialog.tlk" ]] || die "dialog.tlk not found in $GAME"

if kmrp_still_applied; then
  cat >&2 <<EOF
KMRP is still applied to $GAME.
Open the KMRP AppImage and press Restore Original, then run this script again.
This script does not remove the AppImage.
EOF
  exit 1
fi

override_count=0
if [[ -d "$GAME/Override" ]]; then
  override_count="$(find "$GAME/Override" -type f | wc -l)"
fi

cat <<EOF
Game: $GAME
Override files to remove: $override_count
Also removes K1DriverCompat.ini and the KMRP folder left in the game directory.
Restores swkotor.ini from KMRP's backup when that backup is present.
Saves and movies stay.
Then Steam verifies app $APPID (modules, dialog.tlk, lips, stream audio).
EOF

if [[ "$YES" != 1 ]]; then
  printf '\nNothing was changed. Re-run with --yes to reset the game.\n'
  exit 0
fi

if [[ -d "$GAME/Override" ]]; then
  find "$GAME/Override" -mindepth 1 -delete
  printf 'Cleared %s\n' "$GAME/Override"
fi

ini_backup="$GAME/KMRP/backups/swkotor.ini"
if [[ -f "$ini_backup" ]]; then
  cp -f "$ini_backup" "$GAME/swkotor.ini"
  printf 'Restored swkotor.ini from the KMRP backup\n'
fi

if [[ -f "$GAME/K1DriverCompat.ini" ]]; then
  rm -f "$GAME/K1DriverCompat.ini"
  printf 'Removed K1DriverCompat.ini\n'
fi

if [[ -d "$GAME/KMRP" ]]; then
  rm -rf "$GAME/KMRP"
  printf 'Removed %s\n' "$GAME/KMRP"
fi

start_verify() {
  local url="steam://validate/$APPID"
  if command -v steam >/dev/null 2>&1; then
    steam "$url" >/dev/null 2>&1 &
    disown || true
    return 0
  fi
  if [[ -x "$HOME/.local/share/Steam/steam.sh" ]]; then
    "$HOME/.local/share/Steam/steam.sh" "$url" >/dev/null 2>&1 &
    disown || true
    return 0
  fi
  return 1
}

printf '\n'
if start_verify; then
  cat <<EOF
Steam is checking KOTOR's files (app $APPID).
Wait until that check finishes before you launch the game.
The download replaces patched modules, dialog.tlk, and audio with the Steam originals.
EOF
else
  cat <<EOF
Steam's command was not found, so the check was not started.
In Steam: Knights of the Old Republic → Properties → Installed Files → Verify integrity of game files.
Wait until that check finishes. It replaces patched modules, dialog.tlk, and audio.
EOF
fi
