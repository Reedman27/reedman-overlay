#!/usr/bin/env bash
# Resolve a branch/tag (default: HEAD) of an upstream repo to a full commit hash and write it to its pin file.
# Usage: scripts/update-pins.sh wm-desktop|dockapps|rustcord [ref]
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
case "${1:-}" in
  wm-desktop) url=https://github.com/Reedman27/wm-desktop.git; file=WM_DESKTOP_REF ;;
  dockapps)   url=https://github.com/Reedman27/dockapps-collection.git; file=DOCKAPPS_REF ;;
  rustcord)   url=https://github.com/Reedman27/rustcord.git; file=RUSTCORD_REF ;;
  *) echo "usage: $0 wm-desktop|dockapps|rustcord [ref]" >&2; exit 2 ;;
esac
ref="${2:-HEAD}"
sha="$(git ls-remote "$url" "$ref" "$ref^{}" | awk 'END{print $1}')"
[[ "$sha" =~ ^[0-9a-f]{40}$ ]] || { echo "could not resolve $ref in $url" >&2; exit 1; }
printf '# Pinned commit for %s (%s). Update with: scripts/update-pins.sh %s [ref]\n%s\n' "$url" "$ref" "$1" "$sha" > "$HERE/$file"
echo "$file -> $sha"
# keep the Chimera cports templates on the same commit; their sha256 needs re-pinning
# afterwards (scripts/pin-chimera.sh, needs network access to github.com)
case "$1" in wm-desktop) tpls=(wm-desktop) ;; dockapps) tpls=(wmvol wmmedia) ;; rustcord) tpls=(rustcord) ;; esac
for t in "${tpls[@]}"; do
  f="$HERE/chimera/user/$t/template.py"
  [[ -f "$f" ]] || continue
  sed -i -E "s/^_commit = \"[0-9a-f]{40}\"/_commit = \"$sha\"/; s/^pkgver = \"([0-9]+(\.[0-9]+)*)\.[0-9]{8}\"/pkgver = \"\1.$(date -u +%Y%m%d)\"/; s/^sha256 = \"[0-9a-f]{64}\"/sha256 = \"$(printf '0%.0s' $(seq 64))\"/" "$f"
  echo "chimera/user/$t -> $sha (sha256 reset; run scripts/pin-chimera.sh)"
done
# openSUSE/Fedora: opensuse/build.sh passes the pinned commit itself, but the specs carry a default for building
# them directly with rpmbuild; keep it on the same commit
case "$1" in wm-desktop) specs=(wm-desktop) ;; dockapps) specs=(wmvol wmmedia) ;; *) specs=() ;; esac
for t in "${specs[@]}"; do
  f="$HERE/opensuse/$t.spec"
  [[ -f "$f" ]] || continue
  sed -i -E "s/^(%\{!\?commit:%global commit )[0-9a-f]{40}\}/\1$sha}/; s/^(%\{!\?snapdate:%global snapdate )[0-9]{8}\}/\1$(date -u +%Y%m%d)}/" "$f"
  echo "opensuse/$t.spec -> $sha"
done
# Gentoo: the 0_pYYYYMMDD snapshot ebuilds build the pinned commit. Copy the live ebuild (same body) to a
# snapshot named after today's date with the new commit, drop the old snapshot and write the Manifest with
# Gentoo's tooling (directly on Gentoo, else in a container via scripts/gentoo.sh).
case "$1" in wm-desktop) gpkgs=(x11-misc/wm-desktop) var=WM_DESKTOP_COMMIT ;; dockapps) gpkgs=(x11-plugins/wmvol x11-plugins/wmmedia) var=DOCKAPPS_COMMIT ;; *) gpkgs=() ;; esac
if (( ${#gpkgs[@]} )); then
  if ! command -v ebuild >/dev/null 2>&1 && ! command -v podman >/dev/null 2>&1 && ! command -v docker >/dev/null 2>&1; then
    echo "Gentoo snapshot NOT moved: need ebuild (Gentoo), podman or docker to write its Manifest." >&2
    exit 0
  fi
  for gp in "${gpkgs[@]}"; do
    pn="${gp#*/}"; d="$HERE/$gp"
    new="$d/$pn-0_p$(date -u +%Y%m%d).ebuild"
    # back up first, so a failed download or container leaves the old, working snapshot in place
    bk="$(mktemp -d)"; cp -a "$d/." "$bk/"
    for old in "$d/$pn"-0_p*.ebuild; do [[ "$old" == "$new" ]] || rm -f "$old"; done
    # the live ebuild carries the same line (unused at 9999) so both files stay identical
    sed -i -E "s/^(\s*$var=)\"[0-9a-f]{40}\"/\1\"$sha\"/" "$d/$pn-9999.ebuild"
    cp "$d/$pn-9999.ebuild" "$new"
    rm -f "$d/Manifest"
    if ! grep -q "$sha" "$new" || ! { if command -v ebuild >/dev/null 2>&1; then ebuild "$new" manifest; else "$HERE/scripts/gentoo.sh" manifest "$gp"; fi; }; then
      rm -rf "$d"; mkdir -p "$d"; cp -a "$bk/." "$d/"; rm -rf "$bk"
      echo "$gp: snapshot NOT moved (could not set $var or write the Manifest); restored" >&2
      exit 1
    fi
    rm -rf "$bk"
    echo "$gp -> $(basename "$new")"
  done
fi
