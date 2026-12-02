#!/usr/bin/env bash
# Install a small KOTOR 1 QoL / bugfix set that stays out of KMRP's way.
#
# KMRP already covers resolution, menus, fonts, HUD scale, high FPS, modern
# GPU lighting, HD item icons, party portraits, map-note corrections, and
# marked empty containers. This script does not install any of that, and it
# does not touch swkotor.exe.
#
# Deadly Stream and Nexus require a free account, so this does not download
# mods. Put the zips in the folders ./prepare creates, then run --install.
# The one download it does make is K1CP's recompiled plc_starmap model. Without
# that pair in Override, Proton on Linux and Steam Deck crashes when leaving
# any area that contains a star map.
#
# The same mod list is the Deck list. Scripts, 2DA, and item files are safe
# there. Do not add Vision Enhancement (Deck crash), Unique Sith Governor, or
# Movie-Style Endgame Holograms (Linux/Mac model crashes).
#
# Order matches the KOTOR Community Portal K1 build for the mods that overlap
# it: small loose fixes, then K1CP, then later Override/patcher mods. NPC
# Alignment Fix is last because its author says later installs overwrite it.
#
# Usage:
#   ./install-qol.sh prepare
#   ./install-qol.sh check
#   ./install-qol.sh install --kmrp-restored
#   ./install-qol.sh install --kmrp-restored --with-gameplay

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GAME="${GAME_DIR:-}"
MODS="${MODS_DIR:-$ROOT/mods}"
WORK="${WORK_DIR:-$ROOT/.work}"
HOLO_ZIP="${HOLO_ZIP:-$ROOT/HoloPatcher Linux.zip}"
HOLO="$WORK/HoloPatcher"
OVERRIDE="$GAME/Override"
STARMAP_COMMIT="97a52f82fa51d9787603f2f453802dacadda8d4f"
STARMAP_BASE="https://raw.githubusercontent.com/KOTORCommunityPatches/K1_Community_Patch/${STARMAP_COMMIT}/tslpatchdata"

ASSET_EXT='2da|ncs|utc|uti|utp|utd|ute|utm|dlg|vis|tga|tpc|txi|mdl|mdx|gui|lip|wav|mp3|ssf|git|are|nss|lyt|wok|pwk|dwk'

WITH_GAMEPLAY=0
KMRP_RESTORED=0
MODE=""

die() { printf 'error: %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<'EOF'
Usage: install-qol.sh <prepare|check|install> [options]

  prepare   Create mods/<name>/DOWNLOAD.txt with the page to download from.
  check     Show which archives are present. Does not change the game.
  install   Patch the game. Refuses to run while KMRP is still applied.

Options for install:
  --kmrp-restored   You already pressed Restore Original in the KMRP AppImage.
  --with-gameplay   Also install Balanced Pazaak and Repair Affects Stun Droid.

Environment:
  GAME_DIR   Game folder containing swkotor.exe. Auto-detected from Steam
             library folders when unset, including the Deck internal drive
             and a microSD library.
  MODS_DIR   Folder of per-mod downloads (default: ./mods)
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    prepare|check|install) MODE="$1" ;;
    --kmrp-restored) KMRP_RESTORED=1 ;;
    --with-gameplay) WITH_GAMEPLAY=1 ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown argument: $1" ;;
  esac
  shift
done

[[ -n "$MODE" ]] || { usage; exit 1; }

# id|required|label|url|notes
MODS_TABLE=$(cat <<'EOF'
jc-minor-fixes|1|JC's Minor Fixes 1.1|https://deadlystream.com/files/file/1333-jcs-minor-fixes-for-k1/|Loose files. Straight fixes and the non-uniform "things what bother me" files only. Resolution Fixes are skipped because KMRP owns resolution. The Bug Fixes folder is skipped because K1CP installs those fixes.
k1cp|1|KOTOR 1 Community Patch 1.10.1|https://deadlystream.com/files/file/1258-kotor-1-community-patch/|English install. Get 1.10.1, not 1.10.0. Required on desktop and Steam Deck.
k1cp-hotfix|0|K1CP Linux starmap model|https://deadlystream.com/files/file/1258-kotor-1-community-patch/|Optional. If this folder is empty, the installer downloads plc_starmap.mdl and plc_starmap.mdx from the K1CP repo and copies them into Override. That pair is what stops the Proton crash when leaving a star-map area on Linux and Steam Deck.
ebon-hawk-camera|1|Ebon Hawk Camera Replacement 1.1|https://deadlystream.com/files/file/827-ebon-hawk-camera-replacement/|Pulls the ship camera back. Hard-conflicts with any other mod that replaces m12aa.vis.
security-spikes|1|JC's Security Spikes for K1 1.2.2|https://deadlystream.com/files/file/1439-jcs-security-spikes-for-k1/|Installs the Usable Spikes option. PC spikes do nothing without this. Start a new game.
logical-datapads|1|Logical Datapads 1.0.0|https://deadlystream.com/files/file/2008-logical-datapads/|English item names. Start a new game. Not compatible with other datapad UTI edits.
kudos-pazaak|1|Kudos Pazaak Counter Overflow Fix 1.0|https://deadlystream.com/files/file/3045-kudos-pazaak-counter-overflow-fix/|One script. Compatible with K1CP. Stops Kudos resetting after 128 wins.
npc-alignment|1|NPC Alignment Fix 1.1|https://deadlystream.com/files/file/1866-npc-alignment-fix/|Installed last. Makes Solari and other alignment gear apply to the enemies they should.
balanced-pazaak|0|Balanced Pazaak 1.0|https://deadlystream.com/files/file/1270-balanced-pazaak/|Optional, --with-gameplay. Lowers opponent decks one tier. Does not fix lucky NPC draws.
repair-stun|0|Repair Affects Stun Droid 1.0.1|https://deadlystream.com/files/file/2502-repair-affects-stun-droid-k1/|Optional, --with-gameplay. Stun/Disable/Destroy Droid scale with Repair.
EOF
)

want_mod() {
  local id="$1" required="$2"
  [[ "$required" == 1 ]] && return 0
  case "$id" in
    k1cp-hotfix) return 0 ;;
    balanced-pazaak|repair-stun) [[ "$WITH_GAMEPLAY" == 1 ]] ;;
    *) return 1 ;;
  esac
}

note_for() {
  local id="$1"
  printf '%s\n' "$MODS_TABLE" | awk -F'|' -v id="$id" '$1==id {print $5; exit}'
}

url_for() {
  local id="$1"
  printf '%s\n' "$MODS_TABLE" | awk -F'|' -v id="$id" '$1==id {print $4; exit}'
}

label_for() {
  local id="$1"
  printf '%s\n' "$MODS_TABLE" | awk -F'|' -v id="$id" '$1==id {print $3; exit}'
}

prepare_dirs() {
  local id required label url notes
  while IFS='|' read -r id required label url notes; do
    [[ -n "$id" ]] || continue
    mkdir -p "$MODS/$id"
    cat >"$MODS/$id/DOWNLOAD.txt" <<EOF
$label
$url

$notes

Put the downloaded archive in this folder. One .zip, .7z, or .rar.
Leave this DOWNLOAD.txt here; the installer ignores it.
EOF
  done <<<"$MODS_TABLE"
  printf 'Created %s\n' "$MODS"
  printf 'Download each mod into the matching folder, then run: %s check\n' "$0"
}

find_archive() {
  local dir="$1"
  local -a hits=()
  local f
  [[ -d "$dir" ]] || return 1
  shopt -s nullglob
  for f in "$dir"/*; do
    [[ -f "$f" ]] || continue
    case "${f,,}" in
      *.zip|*.7z|*.rar) hits+=("$f") ;;
    esac
  done
  shopt -u nullglob
  if [[ ${#hits[@]} -eq 0 ]]; then
    return 1
  fi
  if [[ ${#hits[@]} -gt 1 ]]; then
    die "more than one archive in $dir"
  fi
  printf '%s\n' "${hits[0]}"
}

check_mods() {
  local id required label missing=0 archive
  printf '%-22s %s\n' "MOD" "ARCHIVE"
  while IFS='|' read -r id required label url notes; do
    [[ -n "$id" ]] || continue
    want_mod "$id" "$required" || continue
    if archive="$(find_archive "$MODS/$id" 2>/dev/null)"; then
      printf '%-22s %s\n' "$id" "$(basename "$archive")"
    elif [[ "$id" == "k1cp-hotfix" ]]; then
      printf '%-22s %s\n' "$id" "will download plc_starmap.mdl and .mdx"
    else
      printf '%-22s %s\n' "$id" "MISSING  $(url_for "$id")"
      if [[ "$required" == 1 ]]; then
        missing=1
      fi
    fi
  done <<<"$MODS_TABLE"
  return "$missing"
}

kmrp_still_applied() {
  [[ -f "$GAME/patches/kmrp.dll" ]] && return 0
  [[ -f "$GAME/kpm_install_state.json" ]] && grep -q '"kmrp"' "$GAME/kpm_install_state.json" && return 0
  return 1
}

on_deck() {
  [[ "${USER:-}" == "deck" ]] && return 0
  [[ -f /etc/os-release ]] && grep -qi steamdeck /etc/os-release && return 0
  return 1
}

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
      OVERRIDE="$GAME/Override"
      return 0
    fi
  done
  return 1
}

require_game() {
  detect_game || die "swkotor.exe not found. Set GAME_DIR to the folder that contains it. On a Deck that is usually ~/.local/share/Steam/steamapps/common/swkotor, or steamapps/common/swkotor on the microSD."
  [[ -f "$GAME/dialog.tlk" ]] || die "dialog.tlk not found in $GAME"
  mkdir -p "$OVERRIDE"
  printf 'Game: %s\n' "$GAME"
}

require_holo() {
  mkdir -p "$WORK"
  if [[ ! -x "$HOLO" ]]; then
    [[ -f "$HOLO_ZIP" ]] || die "HoloPatcher zip not found: $HOLO_ZIP"
    command -v unzip >/dev/null || die "unzip is required"
    unzip -o -q "$HOLO_ZIP" -d "$WORK"
    [[ -f "$HOLO" ]] || die "zip did not contain HoloPatcher"
    chmod +x "$HOLO"
  fi
}

extract_archive() {
  local archive="$1" dest="$2"
  rm -rf "$dest"
  mkdir -p "$dest"
  case "${archive,,}" in
    *.zip)
      unzip -o -q "$archive" -d "$dest"
      ;;
    *.7z)
      command -v 7z >/dev/null || die "7z is required to extract $archive"
      7z x -y "-o$dest" "$archive" >/dev/null
      ;;
    *.rar)
      command -v unrar >/dev/null || command -v 7z >/dev/null || die "unrar or 7z is required to extract $archive"
      if command -v unrar >/dev/null; then
        unrar x -o+ "$archive" "$dest/" >/dev/null
      else
        7z x -y "-o$dest" "$archive" >/dev/null
      fi
      ;;
    *) die "unsupported archive: $archive" ;;
  esac
}

find_one_dir() {
  local root="$1" name="$2"
  find "$root" -type d -iname "$name" -print -quit
}

find_changes_ini() {
  local root="$1"
  find "$root" -type f -iname 'changes.ini' -print -quit
}

copy_assets() {
  local src="$1"
  local f base lower dest skip
  [[ -d "$src" ]] || die "missing folder: $src"
  while IFS= read -r -d '' f; do
    base="$(basename "$f")"
    case "$base" in
      readme*|README*|*.txt|*.url|*.html|*.pdf|changes.ini|tslpatcher.ini) continue ;;
    esac
    case "${base,,}" in
      n_admrlsaulkar.mdl|n_admrlsaulkar.mdx|n_sithcomf.mdl|n_sithcomf.mdx|n_sithcomm.mdl|n_sithcomm.mdx)
        printf '  skip %s\n' "$base"
        continue
        ;;
    esac
    lower="${base,,}"
    dest="$OVERRIDE/$lower"
    if [[ -e "$dest" && "$f" -ef "$dest" ]]; then
      continue
    fi
    cp -f "$f" "$dest"
    printf '  %s\n' "$lower"
  done < <(find "$src" -type f -regextype posix-extended -iregex ".*\\.($ASSET_EXT)" -print0)
}

namespace_count() {
  local ini="$1"
  awk '
    BEGIN { IGNORECASE=1; in_ns=0 }
    /^\[/ { in_ns = ($0 ~ /^\[Namespaces\]/) }
    in_ns && /^[Nn]ame[0-9]+/ { c++ }
    END { print c+0 }
  ' "$ini"
}

namespace_lines() {
  local ini="$1"
  awk '
    BEGIN { IGNORECASE=1; in_ns=0 }
    /^\[/ { in_ns = ($0 ~ /^\[Namespaces\]/) }
    in_ns && /^[Nn]ame[0-9]+/ { print }
  ' "$ini"
}

pick_namespace() {
  local ini="$1" pattern="$2"
  awk -v pat="$pattern" '
    BEGIN { IGNORECASE=1; in_ns=0 }
    /^\[/ { in_ns = ($0 ~ /^\[Namespaces\]/) }
    in_ns && /^[Nn]ame[0-9]+/ {
      line=$0
      sub(/^[Nn]ame/, "", line)
      idx=line
      sub(/=.*/, "", idx)
      val=line
      sub(/^[0-9]+=/, "", val)
      if (val ~ pat) { print idx+0; exit }
    }
  ' "$ini"
}

run_holo() {
  local src="$1" index="${2:-}"
  local ini tslpatchdata args=()
  ini="$(find_changes_ini "$src")"
  [[ -n "$ini" ]] || die "no changes.ini under $src"
  tslpatchdata="$(dirname "$ini")"
  args=(--game-dir "$GAME" --tslpatchdata "$tslpatchdata" --install --console)
  if [[ -n "$index" ]]; then
    args+=(--namespace-option-index "$index")
  elif [[ "$(namespace_count "$ini")" -gt 1 ]]; then
    printf 'Install options in %s:\n' "$ini" >&2
    namespace_lines "$ini" >&2
    die "this mod has more than one install option and none was selected"
  fi
  printf 'HoloPatcher %s\n' "$tslpatchdata"
  "$HOLO" "${args[@]}"
}

install_jc() {
  local src="$1" d
  local -a wanted=()
  while IFS= read -r d; do
    [[ -n "$d" ]] || continue
    case "$(basename "$d" | tr '[:upper:]' '[:lower:]')" in
      *"straight fix"*) wanted+=("$d") ;;
      *"aesthetic"*) wanted+=("$d") ;;
      *"bother"*) wanted+=("$d") ;;
    esac
  done < <(find "$src" -type d)
  [[ ${#wanted[@]} -gt 0 ]] || die "JC's Minor Fixes folders not found (expected Straight Fixes / Aesthetic / Things What Bother Me)"
  local folder
  for folder in "${wanted[@]}"; do
    printf 'JC folder: %s\n' "$folder"
    copy_assets "$folder"
  done
}

install_k1cp() {
  local src="$1"
  run_holo "$src"
  local ini tsl d
  ini="$(find_changes_ini "$src")"
  tsl="$(dirname "$ini")"
  # Some packs ship a loose patch beside tslpatchdata. Copy assets that are
  # outside the patcher folder. Skip the patcher tree itself.
  while IFS= read -r d; do
    [[ -n "$d" ]] || continue
    case "$(basename "$d" | tr '[:upper:]' '[:lower:]')" in
      tslpatchdata|override|backup|backup[0-9]*) continue ;;
    esac
    case "$(basename "$d" | tr '[:upper:]' '[:lower:]')" in
      *patch*|*hotfix*|*override*)
        printf 'K1CP loose folder: %s\n' "$d"
        copy_assets "$d"
        ;;
    esac
  done < <(find "$src" -type d ! -path "$tsl" ! -path "$tsl/*")
}

install_hotfix() {
  local src="$1"
  printf 'K1CP Linux starmap hotfix\n'
  copy_assets "$src"
}

install_camera() {
  local src="$1" f
  printf 'Ebon Hawk camera\n'
  local found=0
  while IFS= read -r -d '' f; do
    found=1
    cp -f "$f" "$OVERRIDE/$(basename "${f,,}")"
    printf '  %s\n' "$(basename "${f,,}")"
  done < <(find "$src" -type f \( -iname '*.2da' -o -iname '*.vis' \) -print0)
  [[ "$found" == 1 ]] || die "camera mod has no 2da or vis file"
}

install_kudos() {
  local src="$1" f
  f="$(find "$src" -type f -iname 'k_ptat_paz_rese2.ncs' -print -quit)"
  [[ -n "$f" ]] || die "k_ptat_paz_rese2.ncs not found in the Kudos archive"
  cp -f "$f" "$OVERRIDE/k_ptat_paz_rese2.ncs"
  printf '  k_ptat_paz_rese2.ncs\n'
}

install_spikes() {
  local src="$1" ns tsl idx
  # Options are listed in namespaces.ini next to the patch data. HoloPatcher
  # has to be pointed at that folder, with the option index. The inner
  # changes.ini alone makes it report that no mod was chosen. Namespace1 is
  # the Usable option.
  ns="$(find "$src" -type f -iname 'namespaces.ini' -print -quit)"
  [[ -n "$ns" ]] || die "Security Spikes has no namespaces.ini"
  tsl="$(dirname "$ns")"
  idx="$(awk '
    {
      line=tolower($0)
      sub(/\r/, "", line)
      if (line ~ /^namespace[0-9]+=usable$/) {
        sub(/^namespace/, "", line)
        sub(/=.*/, "", line)
        print line
        exit
      }
    }
  ' "$ns")"
  [[ -n "$idx" ]] || die "namespaces.ini has no usable option"
  # Namespace1 is the first entry. HoloPatcher's index is zero-based.
  idx=$((idx - 1))
  printf 'Security Spikes: Usable (namespace index %s)\n' "$idx"
  "$HOLO" --game-dir "$GAME" --tslpatchdata "$tsl" --namespace-option-index "$idx" --install --console
}

install_loose_or_patch() {
  local src="$1"
  if [[ -n "$(find_changes_ini "$src")" ]]; then
    run_holo "$src"
  else
    copy_assets "$src"
  fi
}

ensure_starmap() {
  local dest_mdl="$OVERRIDE/plc_starmap.mdl"
  local dest_mdx="$OVERRIDE/plc_starmap.mdx"
  local archive="" src mdl="" mdx=""
  if archive="$(find_archive "$MODS/k1cp-hotfix" 2>/dev/null)"; then
    src="$WORK/src-k1cp-hotfix"
    [[ -d "$src" ]] || extract_archive "$archive" "$src"
    mdl="$(find "$src" -type f -iname 'plc_starmap.mdl' -print -quit)"
    mdx="$(find "$src" -type f -iname 'plc_starmap.mdx' -print -quit)"
  fi
  if [[ -n "$mdl" && -n "$mdx" ]]; then
    cp -f "$mdl" "$dest_mdl"
    cp -f "$mdx" "$dest_mdx"
    printf 'Starmap model from %s\n' "$(basename "$archive")"
  else
    command -v curl >/dev/null || die "curl is required to download plc_starmap.mdl and plc_starmap.mdx"
    mkdir -p "$WORK/starmap"
    printf 'Downloading K1CP starmap model for Proton / Steam Deck\n'
    curl -fL --retry 3 -o "$WORK/starmap/plc_starmap.mdl" "$STARMAP_BASE/plc_starmap.mdl"
    curl -fL --retry 3 -o "$WORK/starmap/plc_starmap.mdx" "$STARMAP_BASE/plc_starmap.mdx"
    cp -f "$WORK/starmap/plc_starmap.mdl" "$dest_mdl"
    cp -f "$WORK/starmap/plc_starmap.mdx" "$dest_mdx"
  fi
  [[ -s "$dest_mdl" && -s "$dest_mdx" ]] || die "plc_starmap.mdl or plc_starmap.mdx is missing from Override"
  printf '  plc_starmap.mdl (%s bytes)\n' "$(wc -c <"$dest_mdl")"
  printf '  plc_starmap.mdx (%s bytes)\n' "$(wc -c <"$dest_mdx")"
}

lowercase_override() {
  local f dir base lower target
  while IFS= read -r -d '' f; do
    dir="$(dirname "$f")"
    base="$(basename "$f")"
    lower="${base,,}"
    [[ "$base" == "$lower" ]] && continue
    target="$dir/$lower"
    if [[ -e "$target" ]]; then
      printf 'case collision, leaving %s\n' "$base" >&2
      continue
    fi
    mv "$f" "$target"
  done < <(find "$OVERRIDE" -type f -print0)
}

install_all() {
  require_game
  if kmrp_still_applied && [[ "$KMRP_RESTORED" != 1 ]]; then
    cat >&2 <<EOF
KMRP is still applied to this install.
Do not uninstall the Gear Lever AppImage.

1. Launch "KMRP Installer".
2. Press Restore Original.
3. Re-run: $0 install --kmrp-restored

Content mods are installed before KMRP. K1CP edits dialog.tlk and modules.
Restoring first lets KMRP merge those files when you press Start Patching again.
EOF
    exit 1
  fi
  if kmrp_still_applied && [[ "$KMRP_RESTORED" == 1 ]]; then
    die "--kmrp-restored was set, but patches/kmrp.dll or kpm_install_state.json still lists kmrp. Restore Original has not finished."
  fi

  check_mods || die "required archives are missing. Run: $0 prepare"

  require_holo
  mkdir -p "$OVERRIDE"
  local id required label archive src
  while IFS='|' read -r id required label url notes; do
    [[ -n "$id" ]] || continue
    want_mod "$id" "$required" || continue
    archive="$(find_archive "$MODS/$id" || true)"
    if [[ -z "$archive" ]]; then
      printf 'skip %s (no archive)\n' "$id"
      continue
    fi
    printf '\n== %s ==\n' "$label"
    src="$WORK/src-$id"
    extract_archive "$archive" "$src"
    case "$id" in
      jc-minor-fixes) install_jc "$src" ;;
      k1cp) install_k1cp "$src" ;;
      k1cp-hotfix) install_hotfix "$src" ;;
      ebon-hawk-camera) install_camera "$src" ;;
      security-spikes) install_spikes "$src" ;;
      kudos-pazaak) install_kudos "$src" ;;
      *) install_loose_or_patch "$src" ;;
    esac
  done <<<"$MODS_TABLE"

  lowercase_override
  ensure_starmap

  cat <<EOF

Installed into $GAME
Override file count: $(find "$OVERRIDE" -type f | wc -l)

Next, on this PC or on a Steam Deck:
  1. Launch the KMRP 1.6 AppImage and press Start Patching.
     On SteamOS, if the AppImage does not start, run it with --appimage-extract-and-run.
  2. In Steam, set KOTOR's controller layout to Gamepad. A mouse layout gives the game no controller.
  3. Cap the game at 60 FPS. KMRP's high-FPS option is safe to leave on, and 60 avoids the old animation bugs. The Deck LCD is already 60 Hz. Set an OLED Deck to 60 in the performance menu.
  4. Use a stable Proton or Proton-GE. Proton Experimental has put KMRP's menu in a tiny corner of the Deck screen.
  5. Start a new game.

Do not add Vision Enhancement on a Deck. It crashes there. Also skip Unique Sith Governor and Movie-Style Endgame Holograms on Linux and Steam Deck; their models crash. This list does not install them.
EOF
  if on_deck; then
    cat <<'EOF'

This machine looks like a Steam Deck. Run the script from Desktop Mode.
The game folder above is the one that was patched. If KOTOR is also installed
on the microSD, set GAME_DIR to that copy and run the install again.
EOF
  fi
}

case "$MODE" in
  prepare) prepare_dirs ;;
  check)
    require_game
    if kmrp_still_applied; then
      printf 'KMRP: still applied. Restore Original before install.\n'
    else
      printf 'KMRP: not currently applied.\n'
    fi
    check_mods || true
    ;;
  install) install_all ;;
esac
