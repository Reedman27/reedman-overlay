pkgname = "wmmedia"
# dockapps-collection has no tagged releases; this pins a commit of `main`
# (move it forward with scripts/pin-chimera.sh --force wmmedia after editing _commit).
_commit = "519578cbe89815409361702d3396c364cdd8f7a2"
pkgver = "0.0.20261219"
pkgrel = 0
build_wrksrc = "wmmedia"
build_style = "makefile"
make_build_args = ["PREFIX=/usr"]
make_install_args = ["PREFIX=/usr"]
hostmakedepends = ["pkgconf"]
makedepends = [
    "libx11-devel",
    "libxext-devel",
]
depends = ["playerctl"]
pkgdesc = "Media-control dockapp for Window Maker"
license = "MIT"
url = "https://github.com/Reedman27/dockapps-collection"
source = f"{url}/archive/{_commit}.tar.gz"
# filled in by scripts/pin-chimera.sh (needs network access to github.com)
sha256 = "11159d84ec0b03b5a173780f45bae7a2294a71baa8cc5abc6a89778b464b549e"
# the tests start Xvfb and fake players; not available in the build container
options = ["!check"]


def post_install(self):
    self.install_license("LICENSE")
