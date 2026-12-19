# Debian and Devuan release notes

## GitHub Actions usage

The repository uses one combined `ci.yml` workflow for metadata, Chimera template checks,
the Debian package build, and Devuan dependency resolution. It builds the package set once
on Debian and tests those same artifacts on Devuan; it does not build the full package set
twice. Pinned upstreams (Equibop and the rest) are updated by the daily `auto-update.yml`, which only
merges an update after this CI has passed on it.

`publish-apt.yml` runs that same CI on every relevant push to `main` (and after each auto-update that
moved `main`), then signs the `.debs` and deploys them as the APT repository below. The Pages
deployment only accepts `main`.

The combined CI workflow runs as one GitHub-hosted job. Actual monthly Actions usage still
depends on build duration and how often matching branches/PRs are updated; GitHub's included
minutes and storage quotas depend on the account plan.


## Quick start (users)

Prebuilt packages from the signed APT repository (no build tools, a minute or two):

```sh
./bootstrap.sh --repo base wmaker gaming   # pick any of: base desktop wmaker gaming networking development equibop
```

It downloads the repository key, refuses it unless its fingerprint is
`5C77 3472 360D 4BB1 5AD8  7BE7 9FA0 461F F689 E731`, adds the source for your release, prepares
Steam's requirements only if you chose `gaming`, and runs one `apt install`. `cider` and `minecraft`
are not in the repository; leave out `--repo` for those.

Or build everything yourself from source (installs the build tools, builds into `out/`, then installs):

```sh
./bootstrap.sh base wmaker gaming
```

Everything below is for maintainers and troubleshooting; you never need to run those scripts by hand.

## The APT repository

| | |
|---|---|
| URL | `https://reedman27.github.io/reedman-overlay/deb` (note the `/deb`) |
| Suites | `trixie` (Debian 13), `excalibur` (Devuan 6); component `main`; `amd64` |
| Key | [`reedmuhn-archive-keyring.gpg`](https://reedman27.github.io/reedman-overlay/reedmuhn-archive-keyring.gpg) (also [armored](https://reedman27.github.io/reedman-overlay/reedmuhn.asc)), fingerprint `5C773472360D4BB15AD87BE79FA0461FF689E731` |
| Packages | the six metapackages except `reedmuhn-cider`, `wm-desktop`, `wmvol`, `wmmedia`, `equibop` |

By hand, instead of `bootstrap.sh --repo` (use `excalibur` on Devuan):

```sh
sudo curl -fsSLo /usr/share/keyrings/reedmuhn-archive-keyring.gpg https://reedman27.github.io/reedman-overlay/reedmuhn-archive-keyring.gpg
gpg --show-keys /usr/share/keyrings/reedmuhn-archive-keyring.gpg   # check the fingerprint above
echo 'deb [arch=amd64 signed-by=/usr/share/keyrings/reedmuhn-archive-keyring.gpg] https://reedman27.github.io/reedman-overlay/deb trixie main' \
  | sudo tee /etc/apt/sources.list.d/reedmuhn.list
sudo apt update && sudo apt install reedmuhn-base reedmuhn-wmaker
```

`reedmuhn-gaming` additionally needs `sudo scripts/enable-steam-prereqs.sh` first (contrib + i386).


Supported targets: Debian 13 (Trixie) and Devuan 6 (Excalibur). Packages are `amd64` or architecture-independent only.

## Where every dependency comes from

`deb/package-sources.conf` is the single list the tooling uses (generator, build, dependency check).

| Package | Source | Notes |
|---|---|---|
| everything else (`zsh`, `wmaker`, `wine`, `sxhkd`, `wmsystemtray`, ...) | Debian `main` | `wmsystemtray` has a Trixie candidate, so it stays a plain Debian dependency |
| `winetricks` | Debian **contrib** | not installable until `contrib` is enabled |
| `steam-installer` | Debian **contrib** | depends on `steam-libs-i386`, so dpkg also needs the **i386** architecture |
| `wm-desktop`, `wmvol`, `wmmedia` | built here from source (`deb/hosted/`) | built by `scripts/build-deb.sh` |
| `equibop` | upstream amd64 `.deb`, mirrored after a SHA-256 check | built by `scripts/build-deb.sh` |

All of these are hard `Depends:`. Each is part of the advertised selection of its metapackage, and a hard dependency fails loudly (`apt` names the missing package) where a `Recommends:` would let APT skip Steam or Equibop without a word. Only Cider stays a `Recommends:`. `non-free` is not needed by Steam or Wine (it is for proprietary drivers such as NVIDIA); `non-free-firmware` is never touched.

`libsystemd-dev` came in as a dependency of `libdbus-1-dev`. It is a build-time package only: none of the built packages depends on systemd at run time (`wm-desktop` needs `libdbus-1-3`).

## Build

```sh
sudo apt install build-essential dpkg-dev debhelper git pkgconf python3 curl gpg \
  libx11-dev libxext-dev libxft-dev libxinerama-dev libfontconfig-dev libdbus-1-dev libwraster-dev
scripts/build-deb.sh          # metapackages + wm-desktop + wmvol + wmmedia + equibop (verified)
scripts/test-deb.sh           # offline tests, no root or network needed
scripts/check-deps.sh         # on the target machine, after apt-get update
```

The default build produces every package a metapackage needs. Explicit opt-outs: `BUILD_EQUIBOP=0`, `SKIP_WM_DESKTOP=1`, `SKIP_DOCKAPPS=1`. A metapackage that depends on an opted-out package is *not built* and the build says `SKIPPED`, so `out/` never holds an uninstallable metapackage. Opt-in extras: `BUILD_MINECRAFT=1`, `BUILD_CIDER_REPO=1`.

Equibop is downloaded outside `out/`, checked against `EQUIBOP_SHA256` and its control data (name `equibop`, `amd64`, matching version) by `verify_equibop` (in `scripts/deb-common.sh`), and only then copied in. `scripts/update-equibop.sh` pins a new release and refuses to re-pin a version whose hash changed.

## Steam and Winetricks

```sh
sudo scripts/enable-steam-prereqs.sh --dry-run   # show the exact edits
sudo scripts/enable-steam-prereqs.sh             # add contrib, enable i386, apt-get update, verify
```

It extends only the entries APT reports as the Debian/Devuan archive (any file, one-line or deb822), appends components, backs changed files up to `/var/backups/reedmuhn-apt/<timestamp>/` and is idempotent. `--non-free` additionally adds `non-free`. It then checks that `winetricks` and `steam-installer` have candidates.

## Installing

```sh
scripts/build-deb.sh                     # builds everything into out/ from GitHub sources
./bootstrap.sh --local base desktop wmaker   # or: sudo apt install ./out/reedmuhn-*_all.deb ./out/equibop_*_amd64.deb
```

The `.deb` files are also kept for 7 days as the `reedmuhn-debian-packages` artifact of each `publish-apt.yml` run. Run `scripts/enable-steam-prereqs.sh` before installing `reedmuhn-gaming`.

**Devuan must use Devuan's own system repositories.** Do not add Debian's `deb.debian.org` sources to Devuan.

## Current limitations

- The APT repository holds only the newest build of each package (no older versions to downgrade to).
- `reedmuhn-cider` needs the optional Cider repository package and is not part of the default build.
- Tailscale and Firefox-family browsers are not part of the metapackages (no suitable Debian package).
- Hosted source packages track upstream HEAD until `WM_DESKTOP_REF` / `DOCKAPPS_REF` are pinned (`scripts/update-pins.sh`).
