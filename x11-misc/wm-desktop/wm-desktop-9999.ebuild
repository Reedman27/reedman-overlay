# Copyright 2026 Reedman27
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit optfeature toolchain-funcs xdg

# One body for both ebuilds: 9999 follows upstream main, the 0_pYYYYMMDD snapshot is the commit pinned in
# WM_DESKTOP_REF (copy this file and change WM_DESKTOP_COMMIT when the pin moves; see CONTRIBUTING.md).
if [[ ${PV} == 9999 ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/Reedman27/wm-desktop.git"
else
	WM_DESKTOP_COMMIT="0c3cb0039e8fd8dc3754fff11a4810cc6d97d254"
	SRC_URI="https://github.com/Reedman27/wm-desktop/archive/${WM_DESKTOP_COMMIT}.tar.gz -> ${P}.gh.tar.gz"
	S="${WORKDIR}/${PN}-${WM_DESKTOP_COMMIT}"
	KEYWORDS="~amd64"
fi

DESCRIPTION="Window Maker add-ons: notifications, file browser, media keys, wallpapers, menus"
HOMEPAGE="https://github.com/Reedman27/wm-desktop"

LICENSE="MIT"
SLOT="0"
IUSE="+files +mediakeys +notify +palette +wallpaper +wraster +xinerama test"
RESTRICT="!test? ( test )"
# libwraster only matters to the programs that draw or read pictures
REQUIRED_USE="
	wraster? ( || ( files notify wallpaper palette ) )
	xinerama? ( mediakeys )
"

# libwraster is built and installed by x11-wm/windowmaker (wrlib.pc); check with: equery f windowmaker | grep wrlib
DEPEND="
	x11-libs/libX11
	files? (
		x11-libs/libXft
		media-libs/fontconfig
	)
	notify? (
		x11-libs/libXft
		media-libs/fontconfig
		sys-apps/dbus
	)
	mediakeys? (
		x11-libs/libXft
		media-libs/fontconfig
	)
	wallpaper? (
		x11-libs/libXft
		media-libs/fontconfig
	)
	xinerama? ( x11-libs/libXinerama )
	wraster? ( x11-wm/windowmaker )
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
	test? (
		x11-base/xorg-server[xvfb]
		sys-apps/dbus
		dev-libs/glib:2
		media-fonts/dejavu
		x11-misc/xdotool
	)
"

src_configure() {
	# the project is a plain Makefile; its switches are WITH_x=yes|no (yes = fail if the library is missing)
	MY_EMAKE=(
		PREFIX="${EPREFIX}/usr"
		WITH_FILES=$(usex files yes no)
		WITH_MEDIAKEYS=$(usex mediakeys yes no)
		WITH_XINERAMA=$(usex xinerama yes no)
		WITH_WALLPAPER=$(usex wallpaper yes no)
		WITH_PALETTE=$(usex palette yes no)
		WITH_NOTIFY=$(usex notify yes no)
		WITH_WRASTER=$(usex wraster yes no)
	)
	tc-export CC PKG_CONFIG
}

src_compile() {
	emake "${MY_EMAKE[@]}"
}

src_test() {
	# starts its own Xvfb and private D-Bus; needs no display from the build user
	emake "${MY_EMAKE[@]}" check
}

src_install() {
	emake "${MY_EMAKE[@]}" DESTDIR="${D}" install
	einstalldocs
}

pkg_postinst() {
	xdg_pkg_postinst
	elog "To start wmmenud, wmnotify, wmmediakeys and restore your wallpaper with Window Maker:  wm-autostart install"
	elog "(it only edits its own marked block in ~/GNUstep/Library/WindowMaker/autostart)"
	elog "Only one notification daemon can own org.freedesktop.Notifications; stop dunst/mako first."
	if use mediakeys; then
		elog "wmmediakeys finds its helpers at run time; keys already bound in sxhkd/xbindkeys are left to them."
		optfeature "volume keys (PipeWire)" media-video/wireplumber
		optfeature "volume keys (PulseAudio)" media-libs/libpulse
		optfeature "volume keys (plain ALSA)" media-sound/alsa-utils
		optfeature "play/pause/next keys for MPRIS players" media-sound/playerctl
		optfeature "play/pause/next keys for MPD" media-sound/mpc
		# brightnessctl is not in ::gentoo, so it cannot be an optfeature atom
		elog "Brightness keys without a udev rule need brightnessctl on PATH (not packaged in ::gentoo)."
		optfeature "default browser/mail/file manager for the launcher keys" x11-misc/xdg-utils
	fi
	if use wallpaper; then
		elog "wmwallpaper reads Wallpaper Engine's Steam Workshop folders; animated wallpapers need"
		elog "linux-wallpaperengine (https://github.com/Almamu/linux-wallpaperengine, not in ::gentoo) on PATH."
		elog "Without it wallpapers are shown as still pictures."
		optfeature "one monitor list for the animated wallpapers" x11-apps/xrandr
		optfeature "stills of video wallpapers and GIF previews" media-video/ffmpeg
	fi
	if use palette; then
		optfeature "palettes from JPEG/PNG pictures without an X display" media-video/ffmpeg
	fi
}
