# ReedMuhn Overlay

Package recipes for a Window Maker desktop, Rustcord, Equibop, Cider and the Minecraft launcher, on
Chimera, Arch, Debian/Devuan/Ubuntu, Fedora/openSUSE, Void, Gentoo and Alpine.

## Install in one line

```sh
curl -fsSL https://raw.githubusercontent.com/Reedman27/reedman-overlay/main/install.sh | sh -s -- rustcord
```

Swap `rustcord` for whatever you want. It detects your distro, builds what is needed and installs it:

| Pick | You get |
| --- | --- |
| `rustcord` | Rustcord, the native Discord client |
| `base` | zsh, tmux, git, btop, fastfetch and friends |
| `wmaker` | a ready Window Maker desktop (on Chimera it also sets up Xorg, sound and `~/.xinitrc`) |
| `desktop` `gaming` `networking` `development` | more app bundles |
| `equibop` `cider` `minecraft` | single apps |

Combine them: `... | sh -s -- base wmaker rustcord`. Add `--dry-run` to see the steps without changing anything,
and run with no picks for help. Already cloned? Use `./bootstrap.sh rustcord`. To update later, run the same
line again.

Needs only `git` (plus `base-devel` on Arch, `base-cbuild-host` on Chimera). On Gentoo it prints the steps instead
of running them: add the overlay with `eselect repository add reedman git https://github.com/Reedman27/reedman-overlay.git`,
accept its `~amd64` keyword, then `emerge`. Details in [docs/gentoo.md](docs/gentoo.md).

## What is where

| Distro | Where |
| --- | --- |
| Chimera Linux | `chimera/user/` (cports), [docs](docs/chimera.md) |
| openSUSE Tumbleweed/Leap, Fedora | `opensuse/`, `rpm/`, [docs](docs/opensuse.md) |
| Gentoo | the repository root is the overlay (`::reedman`), [docs](docs/gentoo.md) |
| Arch / EndeavourOS | `arch/` |
| Void | `void/` |
| Alpine | `alpine/` (metapackages only) |
| Debian / Devuan / Ubuntu | `deb/`, [docs](docs/debian-devuan.md) (no Rustcord package yet) |

The metapackages for all families are generated from `meta.json` with `python3 scripts/gen.py`.
Rustcord is packaged with its Qt WebEngine frontend (`rustcord-qt`) on Chimera, openSUSE/Fedora, Gentoo and Arch.

## Chimera Linux

Window Maker 0.96.0, wm-desktop, wmvol, wmmedia, sxhkd and Rustcord are source-built cports templates.
See [chimera/README.md](chimera/README.md) and [docs/chimera.md](docs/chimera.md).

## Gentoo

The repository root is the Gentoo overlay `reedman`: the seven ReedMuhn metapackages, `x11-misc/wm-desktop`,
the `wmvol` and `wmmedia` dockapps (pinned snapshots and live ebuilds), `net-im/rustcord` (live),
and repackaged `equibop-bin`, `cider-bin` and `minecraft-launcher-bin`. Every change to it is checked with `pkgcheck`
and real `emerge` builds in a Gentoo container (and weekly, as `::gentoo` moves). Setup, package list and packaging decisions:
[docs/gentoo.md](docs/gentoo.md). Status: maintained, `~amd64` only.

## Other distributions

The repository contains native packaging under `deb/`, `arch/`, `rpm/`, `opensuse/`, `void/`,
and `alpine/`. Generate the metapackages for all supported families with:

```sh
python3 scripts/gen.py
```

Debian/Devuan package build and dependency checks are documented in
[docs/reedmuhn.md](docs/reedmuhn.md). Everything is built from GitHub sources; nothing is pulled from a
private or self-hosted registry.

## CI

Five GitHub Actions workflows build and check the recipes in containers on the free runners: Gentoo
(`pkgcheck` and real `emerge` builds), Debian/Devuan (build, dependency resolution, a real install on Devuan
without systemd), and Chimera (`cbuild`). A daily auto-update keeps every pinned upstream (Equibop, Cider,
the Minecraft launcher, wm-desktop, the dockapps, Rustcord) current: it updates all recipes, runs the full CI
on the result and merges it only when everything passes. What each check proves, its limits, and how to run
the same checks on your own machine: [docs/ci.md](docs/ci.md).

## Contributing and issues

How to add or bump a package and test it locally: [CONTRIBUTING.md](CONTRIBUTING.md). Report problems at
<https://github.com/Reedman27/reedman-overlay/issues>.
