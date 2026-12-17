#!/usr/bin/env bash
# Run Gentoo tooling against this overlay inside a throwaway Gentoo container, so the checks work the same
# on a Fedora or Debian laptop and on a GitHub runner. Nothing is installed on the host; only the container
# engine (podman or docker) is needed.
#
# Usage: scripts/gentoo.sh <command> [args]
#   qa [cat/pkg...]         pkgcheck scan (ebuild syntax, metadata, Manifests, deps); default: everything
#   manifest <cat/pkg>...   regenerate Manifests with `ebuild ... manifest` (downloads the distfiles)
#   build <atom>...         emerge the atoms on the desktop profile; deps come from the binary host if possible
#   deps <atom>...          are the atoms and all their direct dependencies installable with the documented
#                           configuration? (what CI checks for the metapackages)
#   pretend <atom>...       full emerge --pretend (desktop profile); also exercises the rest of ::gentoo
#   shell                   interactive shell in the same environment
#   refresh                 replace the cached ::gentoo tree with the newest gentoo/portage snapshot
#
# Environment: GENTOO_ENGINE (podman|docker, default: podman if present), GENTOO_TEST=1 (build with
# FEATURES=test), GENTOO_STAGE3 / GENTOO_PORTAGE (image names).
#
# Two named volumes are kept between runs and touched by nothing else: reedman-gentoo-tree (the ::gentoo
# repository from the gentoo/portage image) and reedman-gentoo-cache (distfiles and binary packages).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ENGINE="${GENTOO_ENGINE:-$(command -v podman >/dev/null 2>&1 && echo podman || echo docker)}"
STAGE3="${GENTOO_STAGE3:-docker.io/gentoo/stage3:latest}"
PORTAGE="${GENTOO_PORTAGE:-docker.io/gentoo/portage:latest}"
TREE=reedman-gentoo-tree
CACHE=reedman-gentoo-cache

usage() { awk 'NR > 1 && !/^#/ { exit } NR > 1 { sub(/^# ?/, ""); print }' "$0"; exit "${1:-0}"; }
command -v "$ENGINE" >/dev/null 2>&1 || { echo "need podman or docker (set GENTOO_ENGINE)" >&2; exit 2; }

# Fill the tree volume from the gentoo/portage image. An empty named volume is populated with the image's
# content the first time it is mounted, which is why this runs a no-op container.
ensure_tree() {
  if ! "$ENGINE" volume inspect "$TREE" >/dev/null 2>&1; then
    echo "== creating $TREE from $PORTAGE" >&2
    "$ENGINE" pull -q "$PORTAGE" >/dev/null
    "$ENGINE" run --rm -v "$TREE:/var/db/repos/gentoo" "$PORTAGE" /bin/true
  fi
}

# Run a script inside a fresh stage3 container. $1 = ro|rw for the overlay mount.
# label=disable: on SELinux hosts (Fedora) this lets the container read the checkout without relabelling
# the host files; on hosts without SELinux it is a no-op.
in_gentoo() {
  local mode="$1"; shift
  local tty=(); [[ -t 0 && -t 1 ]] && tty=(-it)
  ensure_tree
  "$ENGINE" run --rm "${tty[@]}" --security-opt label=disable \
    -v "$TREE:/var/db/repos/gentoo:ro" \
    -v "$CACHE:/var/cache/reedman" \
    -v "$ROOT:/var/db/repos/reedman:$mode" \
    -e GENTOO_TEST="${GENTOO_TEST:-0}" \
    "$STAGE3" bash -c "$SETUP
$*"
}

# Portage configuration shared by every command. Kept here, not in the repository, so that it can never
# leak into a user's system.
SETUP='set -euo pipefail
mkdir -p /etc/portage/repos.conf /etc/portage/package.accept_keywords /var/cache/reedman/distfiles /var/cache/reedman/binpkgs
cat > /etc/portage/repos.conf/gentoo.conf <<EOF
[DEFAULT]
main-repo = gentoo
[gentoo]
location = /var/db/repos/gentoo
auto-sync = no
EOF
cat > /etc/portage/repos.conf/reedman.conf <<EOF
[reedman]
location = /var/db/repos/reedman
auto-sync = no
EOF
# Containers cannot create the namespaces Portage uses for its network/ipc/pid sandboxes; the
# LD_PRELOAD sandbox (filesystem writes) still runs.
cat >> /etc/portage/make.conf <<EOF
DISTDIR="/var/cache/reedman/distfiles"
PKGDIR="/var/cache/reedman/binpkgs"
FEATURES="\${FEATURES} getbinpkg buildpkg -news -ipc-sandbox -network-sandbox -pid-sandbox -mount-sandbox"
EMERGE_DEFAULT_OPTS="--quiet-build=y --binpkg-respect-use=y"
EOF
# test the overlay as a ~amd64 user would; live (9999) ebuilds need ** on top
echo "*/*::reedman ~amd64" > /etc/portage/package.accept_keywords/reedman
# ::gentoo packages our metapackages need that are only ~amd64 there (documented in docs/gentoo.md)
echo "x11-plugins/wmsystemtray ~amd64" >> /etc/portage/package.accept_keywords/reedman
echo "net-im/rustcord::reedman **" >> /etc/portage/package.accept_keywords/reedman
# the two non-free licences a user must accept by hand (Gentoo only accepts free licences by default)
mkdir -p /etc/portage/package.license
printf "%s\n" "media-sound/cider-bin all-rights-reserved" "games-action/minecraft-launcher-bin Mojang" > /etc/portage/package.license/reedman
[ "$GENTOO_TEST" = 1 ] && echo "FEATURES=\"\${FEATURES} test\"" >> /etc/portage/make.conf
getuto >/dev/null 2>&1 || true
# USE settings a user needs for some metapackage dependencies (documented in docs/gentoo.md): the
# Gentoo binary package of netavark (podman, reedmuhn-networking) requires nftables built with json support,
# and qtwebengine (rustcord) requires libxml2[icu] and virtual/minizip (zlib[minizip] or minizip-ng[compat]).
# qtwebengine bindist: the Gentoo binary host only carries qtwebengine built with USE=bindist; without it
# Portage compiles Chromium from source, which takes longer than the 120-minute job limit.
mkdir -p /etc/portage/package.use
echo "net-firewall/nftables json" > /etc/portage/package.use/reedman
printf "%s\n" "sys-libs/zlib minizip" "sys-libs/minizip-ng compat" "dev-libs/libxml2 icu" \
  "dev-qt/qtwebengine bindist" >> /etc/portage/package.use/reedman
cd /var/db/repos/reedman
'

need_args() { [[ $# -gt 0 ]] || { echo "$CMD needs at least one argument" >&2; usage 2; }; }

CMD="${1:-}"; shift || true
case "$CMD" in
  qa)
    # UnknownCategoryDirs: the other distros live next to the categories (alpine/, deb/, ...); Portage
    # ignores them. Instead of that check, the loop below makes sure every directory that holds an
    # ebuild is a category Portage knows, so a misspelt category cannot hide a package from pkgcheck.
    # optional arguments narrow the scan, e.g. scripts/gentoo.sh qa net-im/rustcord
    targets=""; (( $# )) && targets="$(printf '%q ' "$@")"
    in_gentoo ro '
emerge -q1 --getbinpkg --usepkgonly dev-util/pkgcheck >/dev/null
bad=0
for d in */*/*.ebuild; do
  c="${d%%/*}"
  grep -qx "$c" /var/db/repos/gentoo/profiles/categories profiles/categories || { echo "unknown category: $d"; bad=1; }
done
pkgcheck scan --exit error,warning,style --keywords=-UnknownCategoryDirs '"$targets"' || bad=1
[ "$bad" = 0 ] && echo "pkgcheck: no errors, warnings or style findings"
exit "$bad"'
    ;;
  manifest)
    need_args "$@"
    in_gentoo rw 'for p in '"$(printf '%q ' "$@")"'; do
  for e in "$p"/*.ebuild; do case "$e" in *-9999.ebuild) ;; *) ebuild "$e" manifest; break ;; esac; done
done'
    ;;
  build)
    need_args "$@"
    # The desktop profile is what a user of these X11 packages runs, and what most of Gentoo's binary
    # packages are built for; the bare stage3 profile makes binary deps (pango, gtk) mismatch on USE.
    # Dependencies come from binary packages (Gentoo's, or ones an earlier run built and kept in the cache
    # volume); the requested packages themselves are always compiled from source (--usepkg-exclude).
    names=(); for a in "$@"; do a="${a#[=<>~]}"; a="${a#[=<>~]}"; names+=("${a%%-[0-9]*}"); done
    excl="$(printf '%q' "${names[*]}")"   # one shell word: "cat/a cat/b"
    in_gentoo ro 'echo "*/*::reedman **" >> /etc/portage/package.accept_keywords/reedman
eselect profile set default/linux/amd64/23.0/desktop
emerge -1v --getbinpkg --usepkg --autounmask=n --usepkg-exclude '"$excl"' '"$(printf '%q ' "$@")"
    ;;
  pretend)
    need_args "$@"
    # Resolution against ebuilds only: binary packages carry their builder's USE choices, which would
    # report mismatches a user building from source never sees.
    in_gentoo ro 'eselect profile set default/linux/amd64/23.0/desktop
emerge -pv --autounmask=n --getbinpkg=n --usepkg=n '"$(printf '%q ' "$@")"
    ;;
  deps)
    # For each package: is it installable with the configuration docs/gentoo.md tells users to write, and
    # is every one of its direct dependencies (all USE conditionals included)? Unlike a full `emerge -p`
    # it does not depend on the rest of ::gentoo resolving cleanly on a bare stage3 on that day.
    need_args "$@"
    in_gentoo ro 'eselect profile set default/linux/amd64/23.0/desktop >/dev/null
python3 - '"$(printf '%q ' "$@")"' <<PY
import sys, portage
from portage.dep import Atom, use_reduce
db = portage.db[portage.root]["porttree"].dbapi
bad = 0
for arg in sys.argv[1:]:
    cpv = db.xmatch("bestmatch-visible", Atom(arg))
    if not cpv:
        print(f"NOT INSTALLABLE: {arg} (masked by keyword, licence or mask)"); bad = 1; continue
    deps = " ".join(db.aux_get(cpv, ["DEPEND", "RDEPEND", "BDEPEND", "PDEPEND"]))
    atoms = {a for a in use_reduce(deps, matchall=True, flat=True, token_class=Atom) if isinstance(a, Atom) and not a.blocker}
    missing = sorted(str(a) for a in atoms if not db.xmatch("match-visible", a))
    print(f"{cpv}: {len(atoms)} direct dependencies, {len(missing)} not installable")
    for m in missing:
        print(f"    NOT INSTALLABLE: {m}"); bad = 1
sys.exit(bad)
PY'
    ;;
  shell) in_gentoo rw 'exec bash' ;;
  refresh)
    "$ENGINE" volume rm "$TREE" >/dev/null 2>&1 || true
    "$ENGINE" pull -q "$PORTAGE" >/dev/null
    ensure_tree
    "$ENGINE" run --rm -v "$TREE:/t:ro" "$STAGE3" cat /t/metadata/timestamp.chk
    ;;
  -h|--help|help) usage ;;
  *) usage 2 ;;
esac
