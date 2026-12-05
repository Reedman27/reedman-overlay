#!/usr/bin/env bash
# Bring one pinned upstream up to date in every recipe of the repository (Debian, Gentoo, Chimera, Arch,
# Void, RPM, openSUSE), using the same bump scripts you would run by hand.
#
#   scripts/auto-update.sh equibop|cider|minecraft|wm-desktop|dockapps|rustcord
#
# Does nothing (and changes no file) when the pin is already current. When something changed, the last
# line of output is "SUMMARY: <what changed>", and the same text goes to $AUTO_UPDATE_SUMMARY if set.
# .github/workflows/auto-update.yml runs this daily, tests the result and only then moves main.
# Gentoo Manifests are written by Portage (directly on Gentoo, else in a container via scripts/gentoo.sh).
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
cd "$HERE"

summary() {
  echo "SUMMARY: $*"
  if [[ -n "${AUTO_UPDATE_SUMMARY:-}" ]]; then printf '%s\n' "$*" > "$AUTO_UPDATE_SUMMARY"; fi
}
current() { echo "$1 is current ($2), nothing to do"; exit 0; }
# version of the single ebuild in a package directory: cider-bin-4.0.17.ebuild -> 4.0.17
ebuild_pv() { local f; f="$(ls "$1"/*.ebuild | sort -V | tail -n1)"; f="${f##*/}"; f="${f%.ebuild}"; echo "${f#"$2"-}"; }

# Git-pinned sources: wm-desktop, dockapps-collection, rustcord. update-pins.sh moves the pin file, the Chimera
# templates, the openSUSE spec defaults and the Gentoo snapshot ebuilds; pin-chimera.sh re-pins the
# Chimera source checksums for the new commit.
git_pin() { # <update-pins name> <pin file> <upstream url> <chimera templates...>
  local name="$1" file="$2" url="$3"; shift 3
  local old new
  old="$(tail -n1 "$file")"
  new="$(git ls-remote "$url" HEAD | cut -f1)"
  [[ "$new" =~ ^[0-9a-f]{40}$ ]] || { echo "could not resolve HEAD of $url" >&2; exit 1; }
  [[ "$new" == "$old" ]] && current "$name" "${old:0:7}"
  scripts/update-pins.sh "$name"
  scripts/pin-chimera.sh --force "$@"
  summary "$name ${old:0:7} -> ${new:0:7}"
}

case "${1:-}" in
  equibop)
    old="$(cat EQUIBOP_VERSION)"
    scripts/update-equibop.sh
    new="$(cat EQUIBOP_VERSION)"
    [[ "$new" == "$old" ]] && current Equibop "$old"
    summary "Equibop $old -> $new" ;;

  cider)
    old="$(ebuild_pv media-sound/cider-bin cider-bin)"
    scripts/bump-cider.sh
    new="$(ebuild_pv media-sound/cider-bin cider-bin)"
    [[ "$new" == "$old" ]] && current Cider "$old"
    scripts/bump-chimera.sh
    sed -i "s/^version=.*/version=$new/" void/srcpkgs/cider-bin/template
    sed -i -E "s/^(Version: +).*/\1$new/" rpm/cider-bin.spec
    sed -i "s/cider-v$old-/cider-v$new-/g" rpm/build.sh
    sed -i -E "s/^(%\{!\?cider_version:%global cider_version ).*\}/\1$new}/" opensuse/cider-bin.spec
    summary "Cider $old -> $new" ;;

  minecraft)
    pkg=games-action/minecraft-launcher-bin
    old="$(ebuild_pv $pkg minecraft-launcher-bin)"
    oldsum="$(grep -o 'SHA512 [0-9a-f]*' $pkg/Manifest)"
    scripts/bump-minecraft.sh
    new="$(ebuild_pv $pkg minecraft-launcher-bin)"
    newsum="$(grep -o 'SHA512 [0-9a-f]*' $pkg/Manifest)"
    [[ "$new" == "$old" && "$newsum" == "$oldsum" ]] && current "Minecraft launcher" "$old"
    if [[ "$new" == "$old" ]]; then
      # Mojang's URL is unversioned, but the same version should never change its bytes. Stop for a human.
      echo "Minecraft launcher $old changed its bytes without a new version. Not updating automatically:" >&2
      echo "check the download, then commit the new Manifest by hand if it is genuine." >&2
      exit 1
    fi
    sed -i "s/^version=.*/version=$new/" void/srcpkgs/minecraft-launcher-bin/template
    sed -i -E "s/^(%\{!\?mcver:%global mcver ).*\}/\1$new}/" opensuse/minecraft-launcher-bin.spec
    summary "Minecraft launcher $old -> $new" ;;

  wm-desktop) git_pin wm-desktop WM_DESKTOP_REF https://github.com/Reedman27/wm-desktop.git wm-desktop ;;
  dockapps)   git_pin dockapps DOCKAPPS_REF https://github.com/Reedman27/dockapps-collection.git wmvol wmmedia ;;
  rustcord)   git_pin rustcord RUSTCORD_REF https://github.com/Reedman27/rustcord.git rustcord ;;

  *) echo "usage: $0 equibop|cider|minecraft|wm-desktop|dockapps|rustcord" >&2; exit 2 ;;
esac

# generated files (metapackages, chimera/INDEX.md) must match their sources; CI checks this
python3 scripts/gen.py >/dev/null
