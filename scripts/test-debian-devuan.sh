#!/usr/bin/env bash
# Run the shared ReedMuhn Debian packages once, then resolve the exact same artifacts on Devuan.
# Runs on GitHub Actions (docker) or any Linux host with docker or podman (e.g. Fedora); nothing is
# installed on the host. ENGINE=docker|podman overrides the choice.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ENGINE="${ENGINE:-$(command -v docker >/dev/null 2>&1 && echo docker || echo podman)}"
command -v "$ENGINE" >/dev/null 2>&1 || { echo "docker or podman is required for the combined Debian/Devuan test" >&2; exit 2; }
"$ENGINE" info >/dev/null 2>&1 || { echo "$ENGINE is not usable here" >&2; exit 2; }
# label=disable lets the container use the checkout on SELinux hosts without relabelling it
run() { "$ENGINE" run --rm --security-opt label=disable -v "$ROOT:/workspace" -w /workspace "$@"; }

echo "== Debian: lint, offline tests, build once, resolve dependencies =="
run docker.io/library/debian:trixie bash -Eeuo pipefail -c '
    export DEBIAN_FRONTEND=noninteractive
    apt-get update
    apt-get install -y --no-install-recommends \
      git ca-certificates nodejs python3 curl shellcheck \
      build-essential dpkg-dev debhelper pkgconf gpg
    # build dependencies come from each hosted debian/control (single source of truth;
    # a hand-kept list here drifted and broke the wm-desktop build)
    for d in deb/hosted/*/; do
      [ -f "$d/debian/control" ] || continue
      apt-get build-dep -y --no-install-recommends "./$d"
    done
    shellcheck -x -S warning \
      scripts/build-deb.sh scripts/check-deps.sh scripts/deb-common.sh \
      scripts/enable-steam-prereqs.sh scripts/update-equibop.sh \
      scripts/test-deb.sh
    scripts/test-deb.sh
    scripts/enable-steam-prereqs.sh
    scripts/build-deb.sh
    scripts/check-deps.sh
  '

echo
echo "== Devuan: resolve the same Debian-built packages against Devuan =="
run docker.io/devuan/devuan:excalibur bash -Eeuo pipefail -c '
    export DEBIAN_FRONTEND=noninteractive
    apt-get update
    apt-get install -y --no-install-recommends ca-certificates
    scripts/enable-steam-prereqs.sh
    scripts/check-deps.sh

    # Devuan is Debian without systemd as init (sysvinit, runit or OpenRC). A simulated install cannot
    # show that our packages keep it that way, so really install them: everything except the gaming
    # metapackage (32-bit Steam/Wine stack; it stays covered by the simulation above).
    echo "== Devuan: real install (not a simulation)"
    # ./ makes apt-get treat the arguments as files, not package names
    debs=(); for f in out/*.deb; do case "$f" in *reedmuhn-gaming_*) ;; *) debs+=("./$f") ;; esac; done
    apt-get install -y --no-install-recommends "${debs[@]}"
    echo "== Devuan: init system untouched"
    for p in systemd systemd-sysv; do
      if [ "$(dpkg-query -W -f="\${Status}" "$p" 2>/dev/null)" = "install ok installed" ]; then
        echo "FAIL: installing the ReedMuhn packages pulled in $p" >&2; exit 1
      fi
    done
    dpkg-query -W -f="\${Package} \${Version}\n" sysvinit-core runit-init openrc 2>/dev/null || true
    echo "== Devuan: every program we built finds its shared libraries"
    missing=0; checked=0
    for pkg in wm-desktop wmvol wmmedia; do
      for f in $(dpkg -L "$pkg" | grep -E "^/usr/(s?bin|lib|libexec)/"); do
        [ -f "$f" ] && [ -x "$f" ] || continue
        [ "$(head -c 4 "$f" | tail -c 3)" = ELF ] || continue   # scripts are skipped
        checked=$((checked + 1))
        if ldd "$f" | grep -q "not found"; then echo "FAIL: $f: $(ldd "$f" | grep "not found")" >&2; missing=1; fi
      done
    done
    echo "$checked ELF programs checked"
    [ "$checked" -gt 0 ] && [ "$missing" = 0 ]
  '

echo
echo "PASS: Debian build, Devuan dependency resolution, Devuan install without systemd"
