Name:           wm-desktop
Version:        0.1.0
Release:        1%{?dist}
Summary:        Add-ons for Window Maker: notifications, file browser, media keys, wallpapers, menus
License:        MIT
URL:            https://github.com/Reedman27/wm-desktop
Source0:        wm-desktop-%{version}.tar.gz
# UNVERIFIED names: pkgconfig() BuildRequires so the exact -devel package names don't matter
BuildRequires:  gcc, make, pkgconfig(x11), pkgconfig(xft), pkgconfig(fontconfig), pkgconfig(dbus-1), pkgconfig(wrlib), pkgconfig(xinerama)
# wmmediakeys calls these at run time (wpctl comes with Fedora's default PipeWire)
Recommends:     playerctl, brightnessctl, xdg-utils, xrandr
# wmwallpaper animates with linux-wallpaperengine (not packaged in Fedora) and grabs video stills with ffmpeg (RPM Fusion or ffmpeg-free)
Suggests:       mpc, ffmpeg-free

%description
Notification daemon, file browser and menu tools for Window Maker, themed from
your Window Maker theme. Stop dunst/mako first: only one daemon can own
org.freedesktop.Notifications. wmmediakeys handles the volume, media, brightness
and launcher keys. wmwallpaper shows Wallpaper Engine wallpapers from Steam's folders
(animated with linux-wallpaperengine), and wmpalette restyles Window Maker from them.
Run wm-autostart install to start wmmenud, wmnotify, wmmediakeys and restore the wallpaper.

%prep
%autosetup -n wm-desktop-%{version}

%build
%make_build PREFIX=%{_prefix} WITH_FILES=yes WITH_NOTIFY=yes WITH_MEDIAKEYS=yes WITH_XINERAMA=yes WITH_WALLPAPER=yes WITH_PALETTE=yes WITH_WRASTER=yes

%install
%make_install PREFIX=%{_prefix} WITH_FILES=yes WITH_NOTIFY=yes WITH_MEDIAKEYS=yes WITH_XINERAMA=yes WITH_WALLPAPER=yes WITH_PALETTE=yes WITH_WRASTER=yes

%files
%{_prefix}/*

%changelog
* Sun Nov 15 2026 Reedman27 <213130028+Reedman27@users.noreply.github.com> - 0.1.0-1
- Initial package
