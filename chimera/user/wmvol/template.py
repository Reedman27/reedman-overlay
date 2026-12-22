pkgname = "wmvol"
# dockapps-collection has no tagged releases; this pins a commit of `main`
# (move it forward with scripts/pin-chimera.sh --force wmvol after editing _commit).
_commit = "ed148e4c906e610e27bf6e41aa8c0a24f4e4cf61"
pkgver = "0.0.20261222"
pkgrel = 0
build_wrksrc = "wmvol"
build_style = "makefile"
make_build_args = ["PREFIX=/usr"]
make_install_args = ["PREFIX=/usr"]
hostmakedepends = ["pkgconf"]
makedepends = [
    "freetype-devel",
    "libx11-devel",
    "libxext-devel",
    "libxft-devel",
]
depends = ["wireplumber"]
pkgdesc = "PipeWire volume dockapp for Window Maker"
license = "MIT"
url = "https://github.com/Reedman27/dockapps-collection"
source = f"{url}/archive/{_commit}.tar.gz"
# filled in by scripts/pin-chimera.sh (needs network access to github.com)
sha256 = "43cb141fbf3552c0327fbf412d69d5899c49d802aed53a0141fed4c5b6eb3e3d"
# Xft.h includes <ft2build.h>; cbuild's CFLAGS override drops the Makefile's freetype flags
tool_flags = {"CFLAGS": ["-I/usr/include/freetype2"]}
# the tests start Xvfb and fake players; not available in the build container
options = ["!check"]


def post_install(self):
    self.install_license("LICENSE")
