# Media-control dockapp for Window Maker (from Reedman27/dockapps-collection).
# Plain C. Builds on openSUSE (Tumbleweed, Leap) and Fedora.
# Build with:  opensuse/build.sh wmmedia   (build.sh clones the repo and passes `commit`)
%{!?commit:%global commit 3f7791355951b2c2e43bfd6df35da6ab64efb36a}
%{!?snapdate:%global snapdate 20261209}
%global shortcommit %(echo %{commit} | cut -c1-7)

Name:           wmmedia
Version:        0+git%{snapdate}.%{shortcommit}
Release:        0
Summary:        Media-control dockapp for Window Maker
License:        MIT
URL:            https://github.com/Reedman27/dockapps-collection
Source0:        dockapps-collection-%{commit}.tar.gz
BuildRequires:  gcc
BuildRequires:  make
BuildRequires:  pkgconfig
BuildRequires:  pkgconfig(x11)
BuildRequires:  pkgconfig(xext)
Requires:       playerctl

%description
Media-control dockapp for Window Maker. Part of the ReedMuhn Window Maker environment; runs in the dock.

%prep
%autosetup -n dockapps-collection-%{commit}

%build
make -C wmmedia %{?_smp_mflags} PREFIX=%{_prefix} CFLAGS="%{optflags}" LDFLAGS="%{?build_ldflags}"

%install
make -C wmmedia install PREFIX=%{_prefix} DESTDIR=%{buildroot} CFLAGS="%{optflags}" LDFLAGS="%{?build_ldflags}"

%files
%license wmmedia/LICENSE
%doc wmmedia/README.md
%{_bindir}/wmmedia
%{_mandir}/man1/wmmedia.1*

%changelog
* Fri Nov 20 2026 Reedman27 - 0
- Initial spec
