# Copyright 2026 Reedman27
# Distributed under the terms of the MIT License

EAPI=8

inherit toolchain-funcs optfeature

# The upstream repository holds several dockapps; fetch it whole and build one. 9999 follows upstream main,
# the 0_pYYYYMMDD snapshot is the commit pinned in DOCKAPPS_REF (copy this file and change DOCKAPPS_COMMIT
# when the pin moves; see CONTRIBUTING.md).
if [[ ${PV} == 9999 ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/Reedman27/dockapps-collection.git"
	EGIT_CHECKOUT_DIR="${WORKDIR}/${P}"
	S="${WORKDIR}/${P}/${PN}"
else
	DOCKAPPS_COMMIT="d2939000b5d4c082c91100056685bd9bd68c1712"
	SRC_URI="https://github.com/Reedman27/dockapps-collection/archive/${DOCKAPPS_COMMIT}.tar.gz -> dockapps-collection-${DOCKAPPS_COMMIT}.gh.tar.gz"
	S="${WORKDIR}/dockapps-collection-${DOCKAPPS_COMMIT}/${PN}"
	KEYWORDS="~amd64"
fi

DESCRIPTION="PipeWire volume dockapp for Window Maker with a popup mixer"
HOMEPAGE="https://github.com/Reedman27/dockapps-collection"

LICENSE="MIT"
SLOT="0"

# Upstream tests drive a fake wpctl under Xvfb; not run during emerge.
RESTRICT="test"

DEPEND="
	x11-libs/libX11
	x11-libs/libXext
	x11-libs/libXft
"
# wpctl comes from wireplumber; pactl (libpulse) is optional, wmvol polls without it.
RDEPEND="
	${DEPEND}
	media-video/wireplumber
"
BDEPEND="virtual/pkgconfig"

DOCS=( README.md CHANGELOG.md )

src_compile() {
	# The Makefile uses ?= and += for CC/CFLAGS/LDFLAGS, so the
	# environment (portage's CFLAGS/LDFLAGS) is honoured as-is.
	tc-export CC
	emake
}

src_install() {
	emake DESTDIR="${D}" PREFIX="${EPREFIX}/usr" install
	einstalldocs
}

pkg_postinst() {
	optfeature "instant updates when other programs change the volume (pactl)" media-libs/libpulse
	optfeature "the full mixer behind the popup" media-sound/pavucontrol
}
