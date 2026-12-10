pkgname = "wmvol"
# dockapps-collection has no tagged releases; this pins a commit of `main`
# (move it forward with scripts/pin-chimera.sh --force wmvol after editing _commit).
_commit = "8c55a2f29ff9bbceef49b181929dca8c976e1352"
pkgver = "0.0.20261210"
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
sha256 = "e5f4871ec1ad8ba9396d731bb5d7718d527e296d7efeaf545b68947628b62e9d"
# Xft.h includes <ft2build.h>; cbuild's CFLAGS override drops the Makefile's freetype flags
tool_flags = {"CFLAGS": ["-I/usr/include/freetype2"]}
# the tests start Xvfb and fake players; not available in the build container
options = ["!check"]


def post_install(self):
    self.install_license("LICENSE")
