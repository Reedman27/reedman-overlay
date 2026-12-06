pkgname = "wmmedia"
# dockapps-collection has no tagged releases; this pins a commit of `main`
# (move it forward with scripts/pin-chimera.sh --force wmmedia after editing _commit).
_commit = "d2939000b5d4c082c91100056685bd9bd68c1712"
pkgver = "0.0.20261206"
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
sha256 = "f124d332ba3d894f4af63b4430945d1b1cf8d538f64bc2fe545c5357469892c6"
# the tests start Xvfb and fake players; not available in the build container
options = ["!check"]


def post_install(self):
    self.install_license("LICENSE")
