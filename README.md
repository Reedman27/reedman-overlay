# ReedMuhn Overlay

> **If you are reading this on Forgejo, you cannot commit or do anything here, as these repositories are mirrors. Go to [https://github.com/Reedman27/reedman-overlay](https://github.com/Reedman27/reedman-overlay) instead.**

[![Gentoo CI](https://img.shields.io/github/actions/workflow/status/Reedman27/reedman-overlay/gentoo.yml?branch=main&label=Gentoo%20CI)](https://github.com/Reedman27/reedman-overlay/actions)
[![Debian CI](https://img.shields.io/github/actions/workflow/status/Reedman27/reedman-overlay/publish-apt.yml?branch=main&label=Debian%20CI)](https://github.com/Reedman27/reedman-overlay/actions/workflows/publish-apt.yml)
[![Chimera CI](https://img.shields.io/github/actions/workflow/status/Reedman27/reedman-overlay/chimera.yml?branch=main&label=Chimera%20CI)](https://github.com/Reedman27/reedman-overlay/actions)
[![GitHub issues](https://img.shields.io/github/issues/Reedman27/reedman-overlay)](https://github.com/Reedman27/reedman-overlay/issues)
[![GitHub last commit](https://img.shields.io/github/last-commit/Reedman27/reedman-overlay)](https://github.com/Reedman27/reedman-overlay/commits/main)
[![Supported distributions](https://img.shields.io/badge/distributions-8-blue)](#supported-distributions)

**ReedMuhn Overlay is a collection of native Linux packages, metapackages, and desktop software recipes** maintained across multiple Linux distributions.

It brings together Window Maker utilities, desktop applications, development tools, and software I use across my Linux systems. The goal is to make installing and maintaining that software easier without having to maintain separate installation procedures for every distribution.

| | |
|---|---|
| **Install** | Use the included installer to detect your distribution and install software collections. |
| **Browse** | Explore native packaging recipes for your distribution. |
| **Build on it** | See [Contributing](CONTRIBUTING.md) and the [documentation](#documentation). |

---

## Getting started

The easiest way to get started is through the included installer:

```sh
curl -fsSL https://raw.githubusercontent.com/Reedman27/reedman-overlay/main/install.sh | sh -s -- rustcord
```

The installer detects your distribution, prepares the required build environment, and installs the selected packages.

You can install individual applications or combine multiple software collections.

| Selection | Contents |
|---|---|
| `base` | zsh, fastfetch, tmux, doas, btop, git |
| `wmaker` | Window Maker, wm-desktop, picom, sxhkd, wmclock, wmmon, wmmedia, wmvol, wmsystemtray and Xorg |
| `desktop` | Thunar, File Roller, Alacritty, VLC, PipeWire, pavucontrol, playerctl, Equibop |
| `gaming` | Steam, Wine, winetricks |
| `networking` | NetworkManager, Tailscale, Samba, Podman, chrony |
| `development` | Neovim, git, OpenJDK, ImageMagick and a compiler toolchain |
| `cider` | Cider music client (adds Cider's own repository where needed) |
| `rustcord` | Rustcord, the native Discord client |
| `equibop` | Equibop Discord client on its own |
| `minecraft` | Minecraft launcher |

The first seven are metapackages; their exact contents per distribution are generated from [`meta.json`](meta.json). Items a distribution doesn't carry are left out of its metapackage.

Selections can be combined:

```sh
curl -fsSL https://raw.githubusercontent.com/Reedman27/reedman-overlay/main/install.sh | sh -s -- base wmaker rustcord
```

You can preview installation steps without making changes:

```sh
curl -fsSL https://raw.githubusercontent.com/Reedman27/reedman-overlay/main/install.sh | sh -s -- --dry-run rustcord
```

Already cloned the repository? Run the bootstrap script directly:

```sh
./bootstrap.sh rustcord
```

Running the installer without selections displays available options. Running it again allows you to install additional software or repeat an installation.

### Requirements

The installer requires Git and the appropriate build tools for your distribution.

- **Arch Linux:** `base-devel`
- **Chimera Linux:** `base-cbuild-host`
- **Other supported distributions:** Git and their respective native packaging tools.

Gentoo is handled differently: the installer prints the relevant setup instructions rather than automatically installing packages. See [docs/gentoo.md](docs/gentoo.md).

---

## Supported distributions

ReedMuhn Overlay maintains native packaging across several Linux distribution families.

| Distribution | Packaging | Location |
|---|---|---|
| Chimera Linux | cports | `chimera/user/` |
| Arch Linux / EndeavourOS | PKGBUILDs | `arch/` |
| Debian / Devuan / Ubuntu | DEB | `deb/` |
| Fedora | RPM | `opensuse/` (shared with openSUSE; `rpm/` holds the older Fedora-only specs) |
| openSUSE Tumbleweed / Leap | RPM | `opensuse/` |
| Void Linux | XBPS | `void/` |
| Gentoo | Portage overlay | Repository root |
| Alpine Linux | APK metapackages | `alpine/` |

Package availability differs between distributions. Some applications have native packages on several platforms, while others are only available through selected packaging implementations.

### Metapackages

Metapackages provide convenient collections of related software without requiring users to install every package individually.

Their definitions are maintained centrally in `meta.json` and generated for supported packaging families using:

```sh
python3 scripts/gen.py
```

This keeps package collections consistent and avoids maintaining duplicate definitions across distributions.

---

## Window Maker

Window Maker is one of the central parts of this project.

The repository maintains packaging for Window Maker and several accompanying utilities, with the goal of making a cohesive, lightweight desktop experience easier to install and maintain.

The Chimera Linux packaging includes source-built cports templates for:

- Window Maker 0.96.0
- wm-desktop
- wmvol
- wmmedia
- sxhkd

On Chimera, the installer also handles the Xorg, sound, and `~/.xinitrc` setup required by the Window Maker selection.

For more information, see [chimera/README.md](chimera/README.md) and [docs/chimera.md](docs/chimera.md).

---

## Applications

Alongside the metapackages, the repository maintains recipes for several standalone applications. Where each one is packaged:

| Application | Gentoo | Arch | Chimera | Debian / Devuan | Fedora / openSUSE | Void |
|---|:-:|:-:|:-:|:-:|:-:|:-:|
| Rustcord (Qt WebEngine build, `rustcord-qt`) | ✓ live ebuild | ✓ | ✓ | – | ✓ | – |
| Equibop (Discord client) | ✓ | ✓ | – | ✓ | ✓ | ✓ |
| Cider (Apple Music client) | ✓ | ✓ via Cider's repo | blocked | ✓ via Cider's repo | ✓ | ✓ |
| Minecraft Launcher | ✓ | ✓ | – | – | ✓ | ✓ |
| wm-desktop | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| wmvol, wmmedia | ✓ | ✓ | ✓ | ✓ | ✓ | – |
| Window Maker 0.96.0, sxhkd (source-built) | – | – | ✓ | – | – | – |

Elsewhere Window Maker and sxhkd come from the distribution's own repositories. Alpine only has the metapackages. **wmbat**, the third app in [dockapps-collection](https://github.com/Reedman27/dockapps-collection), isn't packaged here yet; build it from source.

---

## Gentoo overlay

The repository root also serves as a Gentoo Portage overlay named `reedman`.

It contains the ReedMuhn metapackages, Window Maker utilities, Rustcord, and repackaged desktop applications.

Some of the available packages include:

- `x11-misc/wm-desktop`
- `wmvol`
- `wmmedia`
- `net-im/rustcord`
- `equibop-bin`
- `cider-bin`
- `minecraft-launcher-bin`

The overlay includes pinned snapshots and live ebuilds where appropriate.

### Installation

Add the repository using `eselect`:

```sh
eselect repository add reedman git https://github.com/Reedman27/reedman-overlay.git
```

Accept the `~amd64` keyword where required, then install packages using Portage.

The overlay is currently maintained for `~amd64`.

### Package validation

Changes are checked using `pkgcheck` and real `emerge` builds inside a Gentoo container. Weekly checks also help catch compatibility issues as Gentoo's main repository changes.

For setup instructions, package availability, and packaging decisions, see [docs/gentoo.md](docs/gentoo.md).

---

## Other distributions

Native packaging is maintained throughout the repository for Debian-family distributions, Arch, Fedora, openSUSE, Void, and Alpine.

The Debian and Devuan packaging has its own dependency and installation checks, including installation testing on Devuan without systemd.

More detailed packaging information is available in the distribution-specific documentation.

---

## Continuous integration

GitHub Actions automatically builds and checks packages across supported distribution environments.

Current automated checks include:

| Environment | What is tested |
|---|---|
| Gentoo | `pkgcheck` and real `emerge` builds |
| Debian / Devuan | Package builds, dependency resolution, and installation on Devuan without systemd |
| Chimera Linux | `cbuild` package builds |

### Automatic upstream updates

A daily update workflow checks pinned upstream projects and updates their packaging recipes when new versions are available.

This includes:

- Equibop
- Cider
- Minecraft Launcher
- wm-desktop
- Window Maker dockapps
- Rustcord

Updates are tested through the repository's CI workflows before being merged.

For an explanation of what the workflows test, their limitations, and how to run the same checks locally, see [docs/ci.md](docs/ci.md).

---

## Development and packaging philosophy

ReedMuhn Overlay is built around a few straightforward principles:

- **Native packaging:** Prefer the package manager and packaging format provided by each distribution.
- **Maintainability:** Keep recipes understandable and avoid unnecessary complexity.
- **Consistency:** Use shared definitions where possible instead of duplicating package metadata.
- **Transparency:** Document dependencies, packaging decisions, and known limitations.
- **Reproducibility:** Pin upstream sources where appropriate and validate changes through automated builds.
- **Distribution independence:** Avoid tying the repository to private infrastructure or a single Linux distribution.

Packages are built from publicly accessible sources. The project does not depend on private or self-hosted package registries.

---

## Documentation

| Document | Description |
|---|---|
| [Chimera Linux](docs/chimera.md) | cports templates, dependencies, and installation |
| [Gentoo](docs/gentoo.md) | Overlay setup, package list, and packaging decisions |
| [Debian / Devuan](docs/debian-devuan.md) | DEB packaging, dependency checks and the signed APT repository (`bootstrap.sh --repo`) |
| [openSUSE](docs/opensuse.md) | RPM packaging and installation |
| [CI](docs/ci.md) | Automated workflows, testing coverage, and limitations |
| [Contributing](CONTRIBUTING.md) | Adding packages, updating recipes, and testing changes |

---

## Development & AI Assistance

ReedMuhn Overlay was developed with substantial assistance from Anthropic's Claude AI
models, Claude Opus (including Opus 5.6) and Claude Sonnet 5.5.

These models assisted with software architecture, implementation, debugging,
code reviews, testing, documentation, and ongoing development.

The project is maintained by Reedman27, who directs development, makes project
decisions, reviews changes, and tests the results.

AI-assisted development is an important part of the project's workflow, with
changes subject to testing and review.

*ReedMuhn Overlay is an independent project. It is not affiliated with, sponsored by,
or endorsed by Anthropic.*

---

## Contributing

Contributions, bug reports, packaging improvements, and suggestions are welcome.

If you want to add a package, update an existing recipe, or improve support for a distribution, start with [CONTRIBUTING.md](CONTRIBUTING.md).

It explains how to add and update packages, generate metapackages, and test changes locally.

## Bugs and support

- **Found a packaging issue?** [Open an issue](https://github.com/Reedman27/reedman-overlay/issues).
- **Have an improvement in mind?** Contributions and suggestions are welcome.
- **Need documentation?** Start with the distribution-specific guides above.

ReedMuhn Overlay is a personal project maintained in spare time. Support and issue responses are best-effort, and there is no formal support SLA.

## Project status

ReedMuhn Overlay is actively maintained.

Package recipes, distribution support, and upstream versions change over time. Automated builds and dependency checks help catch problems before changes are merged, but CI coverage does not guarantee that every package works on every supported system or configuration.

Check the relevant distribution documentation and package recipes for current availability and known limitations.

## License

The packaging in this repository (ebuilds, Chimera templates, Debian/RPM/Arch recipes, scripts and documentation) is licensed under the [GNU General Public License, version 2](LICENSE), matching the header of the ebuilds. The software these recipes build or repackage keeps its own license, which is stated in each package's `LICENSE` field.
