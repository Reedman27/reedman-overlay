pkgname = "wmmedia"
# dockapps-collection has no tagged releases; this pins a commit of `main`
# (move it forward with scripts/pin-chimera.sh --force wmmedia after editing _commit).
_commit = "08fac6fde57f94018a200b0d57405e60e38b94b8"
pkgver = "0.0.20261223"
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
sha256 = "a3a847f325ee2d2715d249a076cbdc97f6a94187916e84f8f1b233ae8199a6c8"
# the tests start Xvfb and fake players; not available in the build container
options = ["!check"]


def post_install(self):
    self.install_license("LICENSE")
