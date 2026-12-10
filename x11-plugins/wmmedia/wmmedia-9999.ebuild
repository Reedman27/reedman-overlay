# Copyright 2026 Reedman27
# Distributed under the terms of the MIT License

EAPI=8

inherit toolchain-funcs

# The upstream repository holds several dockapps; fetch it whole and build one. 9999 follows upstream main,
# the 0_pYYYYMMDD snapshot is the commit pinned in DOCKAPPS_REF (copy this file and change DOCKAPPS_COMMIT
# when the pin moves; see CONTRIBUTING.md).
if [[ ${PV} == 9999 ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/Reedman27/dockapps-collection.git"
	EGIT_CHECKOUT_DIR="${WORKDIR}/${P}"
	S="${WORKDIR}/${P}/${PN}"
else
	DOCKAPPS_COMMIT="8c55a2f29ff9bbceef49b181929dca8c976e1352"
	SRC_URI="https://github.com/Reedman27/dockapps-collection/archive/${DOCKAPPS_COMMIT}.tar.gz -> dockapps-collection-${DOCKAPPS_COMMIT}.gh.tar.gz"
	S="${WORKDIR}/dockapps-collection-${DOCKAPPS_COMMIT}/${PN}"
	KEYWORDS="~amd64"
fi

DESCRIPTION="Media-control dockapp for Window Maker (playerctl/MPRIS or mpc/MPD)"
HOMEPAGE="https://github.com/Reedman27/dockapps-collection"

LICENSE="MIT"
SLOT="0"

IUSE="mpd"

# Upstream tests need Xvfb and fake players; not run during emerge.
RESTRICT="test"

DEPEND="
	x11-libs/libX11
	x11-libs/libXext
"
RDEPEND="
	${DEPEND}
	media-sound/playerctl
	mpd? ( media-sound/mpc )
"
BDEPEND="virtual/pkgconfig"

DOCS=( README.md CHANGELOG.md )

src_compile() {
	# The Makefile uses ?= for CC/CFLAGS and appends LDFLAGS, so
	# portage's environment is honoured as-is.
	tc-export CC PKG_CONFIG
	emake
}

src_install() {
	emake DESTDIR="${D}" PREFIX="${EPREFIX}/usr" install
	einstalldocs
}
