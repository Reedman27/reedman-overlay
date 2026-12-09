pkgname = "wmmedia"
# dockapps-collection has no tagged releases; this pins a commit of `main`
# (move it forward with scripts/pin-chimera.sh --force wmmedia after editing _commit).
_commit = "3f7791355951b2c2e43bfd6df35da6ab64efb36a"
pkgver = "0.0.20261209"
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
sha256 = "8dca45d8e70308fcf3f283aeb7e2b088455f4f889854bdc5d285f3f879d5b55a"
# the tests start Xvfb and fake players; not available in the build container
options = ["!check"]


def post_install(self):
    self.install_license("LICENSE")
