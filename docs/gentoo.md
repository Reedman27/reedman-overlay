# Gentoo overlay

The repository root is a Gentoo ebuild repository named `reedman` (`profiles/repo_name`). It sits next to
the recipes for other distributions (`alpine/`, `deb/`, `chimera/` ...); Portage ignores those directories.

## Adding the overlay

With `app-eselect/eselect-repository`:

```sh
eselect repository add reedman git https://github.com/Reedman27/reedman-overlay.git
emaint sync -r reedman
```

Or by hand, in `/etc/portage/repos.conf/reedman.conf`:

```ini
[reedman]
location = /var/db/repos/reedman
sync-type = git
sync-uri = https://github.com/Reedman27/reedman-overlay.git
auto-sync = yes
```

Then sync with `emaint sync -r reedman` (or `emerge --sync`). The overlay only adds packages; it has no
profiles of its own and needs nothing but `::gentoo` (`metadata/layout.conf`: `masters = gentoo`).

Every package is keyworded `~amd64` (testing) and the live ebuilds have no keywords, so on a stable system:

```sh
echo '*/*::reedman ~amd64' >> /etc/portage/package.accept_keywords/reedman
echo 'net-im/rustcord::reedman **' >> /etc/portage/package.accept_keywords/reedman   # only for rustcord
echo 'x11-plugins/wmsystemtray ~amd64' >> /etc/portage/package.accept_keywords/reedman  # reedmuhn-wmaker: ~amd64 in ::gentoo
```

Two packages have non-free licences, which Gentoo does not accept by default (`ACCEPT_LICENSE`). Read
them (`/var/db/repos/gentoo/licenses/`) and, if you agree, accept them per package:

```sh
echo 'media-sound/cider-bin all-rights-reserved' >> /etc/portage/package.license/reedman   # Cider, reedmuhn-cider
echo 'games-action/minecraft-launcher-bin Mojang' >> /etc/portage/package.license/reedman
```

`reedmuhn-networking` pulls in podman, whose network backend (`netavark`) needs `nftables` with JSON
support. If emerge stops with `there are no ebuilds built with USE flags to satisfy
"net-firewall/nftables[json]"`, add:

```sh
echo 'net-firewall/nftables json' >> /etc/portage/package.use/reedman
```

`rustcord` pulls in `dev-qt/qtwebengine`, which needs `zlib` built with `minizip` and `libxml2` built with
`icu`. If emerge reports a `libxml2` slot conflict or `there are no ebuilds built with USE flags to satisfy
">=sys-libs/zlib-1.3.1[minizip]"`, add:

```sh
printf '%s\n' 'sys-libs/zlib minizip' 'dev-libs/libxml2 icu' >> /etc/portage/package.use/reedman
```

Optional: `dev-qt/qtwebengine bindist` lets Portage take Qt WebEngine from Gentoo's binary host (built that
way) instead of compiling Chromium, which takes hours. The cost is no proprietary media codecs. CI sets it.

```sh
echo 'dev-qt/qtwebengine bindist' >> /etc/portage/package.use/reedman
```

## Packages

| Package | What | Kind | Versions |
| --- | --- | --- | --- |
| `app-metapackages/reedmuhn-*` (7) | ReedMuhn bundles: base, desktop, wmaker, gaming, networking, development, cider | metapackage, generated from `meta.json` | `1.0.4-r1` |
| `x11-misc/wm-desktop` | Window Maker add-ons ([upstream](https://github.com/Reedman27/wm-desktop)) | built from source | `0_p<date>` (pinned commit), `9999` (live) |
| `x11-plugins/wmvol` | PipeWire volume dockapp ([dockapps-collection](https://github.com/Reedman27/dockapps-collection)) | built from source | `0_p<date>`, `9999` |
| `x11-plugins/wmmedia` | MPRIS/MPD media dockapp (same repository) | built from source | `0_p<date>`, `9999` |
| `net-im/rustcord` | Discord web app in Qt WebEngine ([upstream](https://github.com/Reedman27/rustcord)) | built from source (Rust + C++) | `9999` only |
| `net-im/equibop-bin` | Equibop Discord client | upstream `.deb` repackaged | newest release |
| `media-sound/cider-bin` | Cider Apple Music client (proprietary, paid) | upstream `.deb` repackaged | newest release |
| `games-action/minecraft-launcher-bin` | Mojang's Minecraft launcher 2.x | upstream `.deb` repackaged | newest release |

## Decisions worth knowing

- **`app-metapackages` is our own category.** It is not a `::gentoo` category, so it is declared in
  `profiles/categories`. Without that file Portage does not see the metapackages at all (this was broken
  until December 2026).
- **Metapackages are generated.** Edit `meta.json`, run `python3 scripts/gen.py`, never edit the ebuilds.
  `LICENSE="metapackage"` because they install no files. When only their Gentoo dependencies change,
  raise `gentoo_revision` in `meta.json` (it becomes `-rN`), so installed systems pick up the new list (an installed
  package keeps the dependencies recorded when it was installed; Gentoo policy is to revision-bump).
- **Snapshots and live ebuilds share one file body.** `0_pYYYYMMDD` builds the commit pinned in
  `WM_DESKTOP_REF`/`DOCKAPPS_REF` (the same commits every other distribution builds) and is keyworded;
  `9999` follows upstream `main`. Upstream has no releases, hence the `0_p` version, which sorts below any
  real future release. `scripts/update-pins.sh` moves the snapshots and writes their Manifests.
- **Steam is not in `reedmuhn-gaming` on Gentoo.** `games-util/steam-launcher` lives in the third-party
  [steam-overlay](https://github.com/anyc/steam-overlay), and an overlay may only depend on its master
  (`::gentoo`). Add steam-overlay yourself and `emerge games-util/steam-launcher`.
- **`minecraft-launcher-bin` is not a duplicate of `::gentoo`'s `games-action/minecraft-launcher`**: that
  one is the old 1.x launcher binary, this is the 2.x launcher Mojang ships as a `.deb`. Mojang's URL is
  unversioned, so the Manifest breaks whenever Mojang updates the file; run `scripts/bump-minecraft.sh`.
- **`cider-bin`** is proprietary (`LICENSE="all-rights-reserved"`, `RESTRICT="bindist mirror"`): the
  overlay downloads it from Cider's server, it never redistributes it. It installs under `/opt/cider`,
  keeping Chromium's setuid sandbox helper (`chrome-sandbox`, mode 4711) like upstream's package.
- **`equibop-bin`** is upstream's prebuilt Electron app: `KEYWORDS="-* ~amd64"` (amd64 only) and
  `RESTRICT="strip"` (stripping prebuilt Electron binaries breaks them).
- **`rustcord`** is live-only: `cargo_live_src_unpack` downloads the crates during `src_unpack`, which
  Portage allows for live ebuilds; compiling then runs offline. `RUST_MIN_VER` tells `cargo.eclass` the
  oldest Rust to accept.
- **`wm-desktop` brightness keys** use `brightnessctl` when it is on `PATH`; it is not in `::gentoo`, so
  the ebuild mentions it in a message instead of as an `optfeature`.

## Maintaining it

See [CONTRIBUTING.md](../CONTRIBUTING.md) for adding and bumping packages and [ci.md](ci.md) for the checks.
