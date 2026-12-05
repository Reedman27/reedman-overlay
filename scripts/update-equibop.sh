#!/usr/bin/env bash
# Pin an Equibop release and its locally computed SHA-256 across native package recipes.
# Usage: scripts/update-equibop.sh [VERSION]   (no argument = newest upstream release)
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=scripts/deb-common.sh
. "$HERE/scripts/deb-common.sh"
VER="${1:-}"
if [[ -z "$VER" ]]; then
  loc="$(curl -fsS -o /dev/null -w '%{redirect_url}' https://github.com/Equicord/Equibop/releases/latest)"
  VER="${loc##*/v}"
  [[ "$VER" =~ ^[0-9]+(\.[0-9]+)+$ ]] || { echo "Could not detect the newest Equibop release; pass a version explicitly." >&2; exit 1; }
  echo "Newest Equibop release: $VER"
  current="$(cat "$HERE/EQUIBOP_VERSION" 2>/dev/null || true)"
  if [[ "$VER" == "$current" && "${EQUIBOP_FORCE:-0}" != 1 ]]; then
    echo "Equibop is already current ($VER); skipping download."
    exit 0
  fi
fi
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT
URL="https://github.com/Equicord/Equibop/releases/download/v${VER}/equibop_${VER}_amd64.deb"
curl -fL --retry 3 "$URL" -o "$TMP"
# Structure and metadata first: it must be a Debian package named equibop for amd64 at this version.
verify_equibop --metadata-only "$TMP" "$VER" || exit 1
SUM="$(sha256sum "$TMP" | awk '{print $1}')"
# A release that is already pinned must never silently change under us: that would mean upstream replaced the file.
OLD_SUM="$(tr -d '[:space:]' < "$HERE/EQUIBOP_SHA256" 2>/dev/null || true)"
if [[ "$VER" == "$(cat "$HERE/EQUIBOP_VERSION" 2>/dev/null || true)" && -n "$OLD_SUM" && "$SUM" != "$OLD_SUM" && "${EQUIBOP_FORCE:-0}" != 1 ]]; then
  echo "Equibop $VER is already pinned with SHA-256 $OLD_SUM but the download hashes to $SUM." >&2
  echo "Upstream may have replaced the release file. Investigate; set EQUIBOP_FORCE=1 only if you trust the new file." >&2
  exit 1
fi
if [[ -n "${EQUIBOP_ARTIFACT_DIR:-}" ]]; then
  mkdir -p "$EQUIBOP_ARTIFACT_DIR"
  cp "$TMP" "$EQUIBOP_ARTIFACT_DIR/equibop_${VER}_amd64.deb"
fi
printf '%s\n' "$VER" > "$HERE/EQUIBOP_VERSION"
printf '%s\n' "$SUM" > "$HERE/EQUIBOP_SHA256"

sed -i -E "s/^pkgver=.*/pkgver=${VER}/; s/^sha256sums=.*/sha256sums=('${SUM}')/" "$HERE/arch/equibop-bin/PKGBUILD"
sed -i -E "s/^version=.*/version=${VER}/; s|^distfiles=.*|distfiles=\"${URL}\"|; s/^checksum=.*/checksum=\"${SUM}\"/" "$HERE/void/srcpkgs/equibop-bin/template"
# rpm/build.sh downloads the pinned version, and the spec's Source0 must name the same file
sed -i -E "s/^(Version: +).*/\1${VER}/" "$HERE/rpm/equibop-bin.spec"
sed -i -E "s/^(%\{!\?eqver:%global eqver ).*\}/\1${VER}}/" "$HERE/opensuse/equibop-bin.spec"
if [[ "${EQUIBOP_SKIP_GENTOO:-0}" != 1 ]]; then
  # The ebuild uses ${PV} everywhere, so a version bump is a rename; its Manifest must then be regenerated
  # with Gentoo's own tooling (`ebuild`, or the containerised scripts/gentoo.sh on other distros).
  pkg="$HERE/net-im/equibop-bin"
  old="$(ls "$pkg"/equibop-bin-*.ebuild | head -n1)"
  new="$pkg/equibop-bin-${VER}.ebuild"
  if [[ "$old" != "$new" ]]; then
    if command -v ebuild >/dev/null 2>&1; then mk() { ebuild "$new" manifest; }
    elif command -v podman >/dev/null 2>&1 || command -v docker >/dev/null 2>&1; then mk() { "$HERE/scripts/gentoo.sh" manifest net-im/equibop-bin; }
    else mk() { echo "need ebuild (Gentoo), podman or docker to write the Manifest" >&2; return 1; }
    fi
    # back up first, so a failed download or container leaves the old, working ebuild in place
    bk="$(mktemp -d)"; cp -a "$pkg/." "$bk/"
    mv "$old" "$new"; rm -f "$pkg/Manifest"
    if ! mk; then
      rm -rf "$pkg"; mkdir -p "$pkg"; cp -a "$bk/." "$pkg/"; rm -rf "$bk"
      echo "Gentoo ebuild NOT bumped (Manifest could not be written); the other recipes are updated." >&2
      exit 1
    fi
    rm -rf "$bk"
  fi
else
  echo "Skipping Gentoo ebuild update (EQUIBOP_SKIP_GENTOO=1)."
fi
