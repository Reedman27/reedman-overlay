pkgname = "wm-desktop"
# Upstream has no tagged releases yet, so this pins a commit of `main`
# (move it forward with scripts/pin-chimera.sh --force wm-desktop after editing _commit).
_commit = "88d192a14454a820559e6e0bc6b18edb65b1446d"
pkgver = "0.0.20261220"
pkgrel = 0
build_style = "makefile"
make_build_args = [
    "WITH_FILES=yes",
    "WITH_MEDIAKEYS=yes",
    "WITH_XINERAMA=yes",
    "WITH_WALLPAPER=yes",
    "WITH_PALETTE=yes",
    "WITH_NOTIFY=yes",
    "WITH_WRASTER=yes",
]
# plain Makefile; its install target honours PREFIX and DESTDIR
make_install_args = list(make_build_args)
hostmakedepends = ["pkgconf"]
makedepends = [
    "dbus-devel",
    "fontconfig-devel",
    "libx11-devel",
    "libxft-devel",
    "libxinerama-devel",
    # libwraster (wrlib.pc) is built by the windowmaker template
    "windowmaker-devel",
]
# wmmediakeys calls wpctl/playerctl/mpc/brightnessctl at run time and reports missing ones;
# wmwallpaper uses linux-wallpaperengine, xrandr and ffmpeg the same way
depends = ["windowmaker"]
pkgdesc = "Window Maker add-ons: notifications, files, media keys, wallpapers"
license = "MIT"
url = "https://github.com/Reedman27/wm-desktop"
source = f"{url}/archive/{_commit}.tar.gz"
# filled in by scripts/pin-chimera.sh (needs network access to github.com)
sha256 = "79ee1775db8649d491e9a06d4e03f6da72ceb2a98a02460bbcb85f72bf15b95c"
# the tests start Xvfb, xdotool and a private D-Bus; not in the build container
options = ["!check"]


def post_install(self):
    self.install_license("LICENSE")
