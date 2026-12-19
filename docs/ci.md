# CI: what runs, what it proves, how to run it yourself

All workflows are GitHub Actions on the free `ubuntu-24.04`/`ubuntu-latest` runners. They need no secrets
beyond the automatic `GITHUB_TOKEN`, except `publish-apt.yml`, which signs with `APT_GPG_PRIVATE_KEY`. Every check that matters is a script in `scripts/`, so you can run the
same thing on your own machine (Fedora or Debian, with podman or docker; no Gentoo, Chimera or Devuan
install needed).

## Workflows

| Workflow | Triggers | What it checks |
| --- | --- | --- |
| `gentoo.yml` *Gentoo overlay* | push/PR touching a category dir (`*-*/`), `profiles/`, `metadata/`, `meta.json`, `scripts/gen.py`, `scripts/gentoo.sh`; weekly; manual | **qa job:** generated metapackages are current; `pkgcheck scan` of the overlay in a Gentoo container. **build job:** `gentoo.sh deps`: every package and each of its direct dependencies is installable with the setup `docs/gentoo.md` describes; real `emerge` (compile + install) of the pinned `wm-desktop`, `wmvol`, `wmmedia` snapshots; real fetch + Manifest check + install of `equibop-bin`, `cider-bin`, `minecraft-launcher-bin`; `rustcord` only when started by hand with *with_rustcord*. |
| `ci.yml` *Debian + Devuan + metadata* | PR touching the non-Gentoo recipes, `meta.json`, `scripts/`; called by `publish-apt.yml` and `update-one.yml` | `meta.json` parses; `bash -n` on the shell scripts and PKGBUILDs; Chimera template checks; `gen.py` output matches what is committed. Then `scripts/test-debian-devuan.sh`: ShellCheck, the offline `.deb` tests, a real Debian 13 build of every package, dependency resolution on Debian and Devuan 6, and a **real install on Devuan** that must not pull in systemd. |
| `chimera.yml` *Chimera cports* | push/PR touching `chimera/` | upstream checksums, `ruff` and `cbuild lint`, real `cbuild` builds in cbuild's sandbox; `rustcord` on request or when its template changes. |
| `auto-update.yml` *Auto-update pinned upstreams* | daily; manual | keeps every pin current and merges the update itself once all of the above pass on it; see below. |
| `publish-apt.yml` *Publish APT repository* | push to `main` touching what `ci.yml` checks; after an auto-update that moved `main`; manual | runs `ci.yml` (upload on), then indexes and signs the `.debs` for `trixie` and `excalibur` and deploys them to GitHub Pages (`/deb`). Separate from `ci.yml` because a reusable workflow that asks for `pages`/`id-token` makes every caller fail to start unless it grants them too, and because `update-one.yml`'s `GITHUB_TOKEN` push to `main` starts no push workflows. |
| `update-one.yml` | called by `auto-update.yml` | one pin: update, test (`ci.yml`, `gentoo.yml`, `chimera.yml` on that exact commit), fast-forward `main`. |

## Automatic updates

Everything pinned in this repository follows upstream by itself:

| Pin | Upstream | Updated in |
| --- | --- | --- |
| `equibop` | newest [Equibop release](https://github.com/Equicord/Equibop/releases) | `EQUIBOP_*`, Arch, Void, RPM, openSUSE, Gentoo |
| `cider` | newest `.deb` in Cider's apt pool | Gentoo, Chimera, Void, RPM, openSUSE |
| `minecraft` | Mojang's `Minecraft.deb` | Gentoo, Void, openSUSE |
| `wm-desktop` | `main` of Reedman27/wm-desktop | `WM_DESKTOP_REF`, Gentoo snapshot, Chimera, openSUSE |
| `dockapps` | `main` of Reedman27/dockapps-collection | `DOCKAPPS_REF`, Gentoo snapshots, Chimera, openSUSE |
| `rustcord` | `main` of Reedman27/rustcord | `RUSTCORD_REF`, Chimera |

Every day `auto-update.yml` takes the pins one after another. For each, `scripts/auto-update.sh <pin>` runs
the same bump scripts you would run by hand. If nothing changed, that's it (a few seconds). If something
changed, the commit goes to the branch `automation/auto-update-<pin>`, the full Debian/Devuan, Gentoo and
Chimera CI runs on exactly that commit (for `rustcord` including the Rustcord builds), and only if all of it
passes is `main` fast-forwarded to it. The commit message names what changed and links the test run.

**When something fails**, nothing reaches `main`. The branch `automation/auto-update-<pin>` keeps the update
for you to look at, the run is red under *Actions*, and GitHub e-mails you about it. The next day the
update is tried again from scratch; a fix upstream (or here) lets it through. The other pins carry on.

Safety rules built in:
- `main` only ever moves by fast-forward to the tested commit. If `main` changed while the tests ran, the
  update is not merged and is redone the next day.
- Equibop: a version that's already pinned must not change its file; the Minecraft launcher must not change
  its bytes without a new version number. Either stops the update for a person to look at.
- Gentoo Manifests are written by Portage from the downloaded file; nothing is hand-edited.
- Hashes are taken from the official download over HTTPS (trust on first use). Cider and Mojang publish no
  separate signed checksums to compare against.

Run one by hand: *Actions > Auto-update pinned upstreams > Run workflow* (all pins), or locally
`scripts/auto-update.sh <pin>` (changes your working tree; review and commit it yourself).
GitHub pauses scheduled workflows in a repository with no activity for 60 days; *Actions* shows a button
to turn them back on.

## What each level of check proves (and does not)

| Level | Tool here | Proves | Does not prove |
| --- | --- | --- | --- |
| Syntax | `bash -n`, `python3 -m json.tool`, pkgcheck's parser | the file parses | that it does anything right |
| Metadata | pkgcheck (`metadata.xml`, licences, categories, USE descriptions) | Portage can read and display the package | that it builds |
| QA | pkgcheck dependency/keyword/Manifest checks, ShellCheck, `cbuild lint` | dependencies exist and are solvable on every amd64 profile; Manifests list every distfile | that the distfile hashes are right; that it compiles |
| Compile | `emerge` (Gentoo), `cbuild pkg` (Chimera), `dpkg-buildpackage` (Debian) | the code builds with that distro's toolchain and flags | that it runs |
| Install | `emerge` merge step, `apt-get install` on Devuan | files land where they should, dependencies are pulled in, the init system is untouched | that the program works |
| Runtime | the `ldd` check on Devuan; upstream test suites in the upstream repos | the binaries find their libraries | real use on a desktop: nothing in CI starts X |

A green `ci.yml` alone says nothing about Gentoo, and a green pkgcheck says nothing about compiling. Look
at the job that covers what you changed.

## Running the checks locally

```sh
scripts/gentoo.sh qa                                   # pkgcheck, ~1 minute after the first run
scripts/gentoo.sh build '=x11-plugins/wmvol-0_p*'      # real Gentoo build
scripts/gentoo.sh deps app-metapackages/reedmuhn-wmaker  # installable with the documented setup?
scripts/gentoo.sh pretend app-metapackages/reedmuhn-wmaker  # full dependency graph, by hand
scripts/gentoo.sh shell                                # poke around in the same environment
scripts/test-debian-devuan.sh                          # Debian build + Devuan resolution and install
```

`scripts/gentoo.sh` starts a fresh `gentoo/stage3` container for each command, with the `::gentoo` tree
from the `gentoo/portage` image and this checkout mounted at `/var/db/repos/reedman`. It keeps two podman/
docker volumes between runs (`reedman-gentoo-tree`, `reedman-gentoo-cache`); `scripts/gentoo.sh refresh`
pulls a newer tree. Nothing is installed on the host. `test-debian-devuan.sh` writes the built packages to
`out/` in the checkout it runs from.

## Known limitations

- **No full dependency-graph test in CI.** `deps` checks each package's *direct* dependencies. A complete
  `emerge --pretend` on a fresh stage3 also resolves the rest of `::gentoo`, and that fails for reasons
  outside this overlay: on the 2026-12-04 tree, mesa pulled two LLVM `libclc` slots into one graph, and
  samba needed `ngtcp2[gnutls]`. Those are a user's `package.use` decisions. Run `gentoo.sh pretend` by hand
  when you want to see them.
- **Binary dependencies and USE flags.** `gentoo.sh build` uses the `desktop` profile and pulls
  dependencies from Gentoo's binary host when their USE flags match; anything else compiles, so the first
  build is slow (Window Maker itself always compiles).
- **Live ebuilds (`9999`)** follow upstream `main`, so their result can change without a commit here. CI
  builds the pinned snapshots instead; `rustcord` (live only) is built only on request.
- **No graphical runtime test.** Nothing starts an X server or a desktop session. wm-desktop's own test
  suite (`USE=test`, Xvfb) runs in its upstream repository, not here.
- **Steam on Gentoo** lives in the third-party steam-overlay, so `reedmuhn-gaming` cannot depend on it;
  see [gentoo.md](gentoo.md).
- **Devuan:** the install test runs in a container, so packages are installed but no init system boots.
  It shows that installing does not replace sysvinit/runit with systemd; it does not start services under
  runit. The gaming metapackage (32-bit Steam/Wine stack) is only resolved, not installed.
- **Upstream download changes.** Mojang serves `Minecraft.deb` at an unversioned URL. When Mojang releases a
  new version, the Gentoo build job fails until the daily auto-update has pinned it (usually the same day).
