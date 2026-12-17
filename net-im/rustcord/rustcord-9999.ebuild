# Copyright 2026 Reedman27
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# cargo.eclass turns this into the Rust dependency (virtual/rust was removed from ::gentoo)
RUST_MIN_VER="1.75.0"

inherit cargo desktop git-r3 xdg

DESCRIPTION="Rust desktop client for the official Discord web app (Qt WebEngine, no Electron)"
HOMEPAGE="https://github.com/Reedman27/rustcord"
EGIT_REPO_URI="https://github.com/Reedman27/rustcord.git"

LICENSE="LGPL-3+"
SLOT="0"
# Live ebuild: no KEYWORDS. cargo_live_src_unpack downloads the crates in src_unpack (Portage allows
# network access there for live ebuilds); compiling then runs offline.
PROPERTIES="live"

DEPEND="
	dev-qt/qtbase:6[dbus,gui,widgets]
	dev-qt/qtwebengine:6[widgets]
	sys-apps/dbus
"
RDEPEND="${DEPEND}"
BDEPEND="virtual/pkgconfig"

src_unpack() {
	git-r3_src_unpack
	# cargo.eclass runs `cargo fetch` in the current directory, which in src_unpack is ${WORKDIR}
	pushd "${S}" >/dev/null || die
	cargo_live_src_unpack
	popd >/dev/null || die
}

src_compile() {
	cargo_src_compile -p rustcord-qt
}

src_install() {
	dobin "$(cargo_target_dir)/rustcord-qt"
	dosym rustcord-qt /usr/bin/rustcord
	domenu packaging/rustcord.desktop
	newicon -s 256 packaging/icons/rustcord-256.png rustcord.png
	einstalldocs
}
