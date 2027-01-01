# Hand maintained (scripts/gen-specs.py skips it, see EXPLICIT there): explicit %files, no catch-all globs.

Name:           orbylis-installer
Version:        27.0
Release:        %autorelease -b 17
Summary:        Orbylis Desktop installer (bootc backend)
License:        GPL-3.0-or-later
URL:            https://github.com/orbylis/orbylis-installer
# This spec lives in the source repository; the archive is "git archive" of the released commit
Source0:        %{name}-%{version}.tar.gz

BuildRequires:  dbus-daemon
BuildRequires:  meson
BuildRequires:  gcc
BuildRequires:  vala
BuildRequires:  gettext
BuildRequires:  desktop-file-utils
BuildRequires:  libappstream-glib
BuildRequires:  iso-codes-devel
BuildRequires:  systemd-rpm-macros
BuildRequires:  pkgconfig(cairo)
BuildRequires:  pkgconfig(gee-0.8)
BuildRequires:  pkgconfig(gio-2.0)
BuildRequires:  pkgconfig(glib-2.0)
BuildRequires:  pkgconfig(gobject-2.0)
BuildRequires:  pkgconfig(granite-9)
BuildRequires:  pkgconfig(gtk4)
BuildRequires:  pkgconfig(gtk4-wayland)
BuildRequires:  pkgconfig(json-glib-1.0)
BuildRequires:  pkgconfig(libnm)
BuildRequires:  pkgconfig(libadwaita-1)
BuildRequires:  pkgconfig(pangocairo)
BuildRequires:  pkgconfig(pantheon-wayland-1)
BuildRequires:  pkgconfig(pwquality)
BuildRequires:  pkgconfig(orbylissettings)
BuildRequires:  pkgconfig(systemd)
BuildRequires:  pkgconfig(xkbregistry)

# Runs on the Live ISO only: it wipes disks and deploys the offline os-image with bootc
Requires:       podman
Requires:       cryptsetup
Requires:       util-linux
Requires:       attr
Requires:       udisks2
Requires:       gdisk
Requires:       parted
Requires:       dosfstools
Requires:       e2fsprogs
Requires:       btrfs-progs
Requires:       xfsprogs
# The partition editor, and the drive type icons. The tools it recommends are needed on the installer medium,
# which skips weak dependencies.
Requires:       orbylis-settings-disks
# Writes the boot passwords chosen on the encryption page
Requires:       /usr/libexec/orbylis-startup
Requires:       exfatprogs
Requires:       ntfsprogs
Requires:       polkit
Requires:       gnome-session
Requires:       orbylis-gala
Requires:       orbylis-pantheon-wayland

%description
Step by step installer for Orbylis Desktop, which originated at elementary OS
and is now maintained by Orbylis. The distinst backend is replaced by a bootc
backend: it partitions the target disk (optionally LUKS2 encrypted) and runs
bootc install to-filesystem from the offline os-image embedded in the Live ISO.

%prep
%autosetup

%build
%meson
%meson_build

%check
%meson_test

%install
%meson_install
%find_lang org.orbylis.installer

%post
%systemd_post org.orbylis.InstallerDaemon.service
%systemd_user_post org.orbylis.installer.service org.orbylis.installer.target

%preun
%systemd_preun org.orbylis.InstallerDaemon.service
%systemd_user_preun org.orbylis.installer.service org.orbylis.installer.target

%postun
%systemd_postun org.orbylis.InstallerDaemon.service
%systemd_user_postun org.orbylis.installer.service org.orbylis.installer.target

%files -f org.orbylis.installer.lang
%license COPYING
%doc README.md
%{_bindir}/org.orbylis.installer
%{_bindir}/org.orbylis.installer-daemon
%{_sysconfdir}/xdg/autostart/org.gnome.SettingsDaemon.MediaKeys-installer.desktop
%{_sysconfdir}/xdg/autostart/org.gnome.SettingsDaemon.Power-installer.desktop
%{_sysconfdir}/xdg/autostart/org.gnome.SettingsDaemon.XSettings-installer.desktop
%{_unitdir}/org.orbylis.InstallerDaemon.service
%{_userunitdir}/gnome-session@installer.target.d/session.conf
%{_userunitdir}/org.orbylis.installer.compositor@wayland.service
%{_userunitdir}/org.orbylis.installer.service
%{_userunitdir}/org.orbylis.installer.target
%{_datadir}/applications/org.orbylis.installer.desktop
%{_datadir}/dbus-1/system.d/org.orbylis.InstallerDaemon.conf
%{_datadir}/glib-2.0/schemas/installer-default-settings.gschema.override
%{_datadir}/gnome-session/sessions/installer.session
%{_datadir}/icons/hicolor/16x16/apps/org.orbylis.installer.svg
%{_datadir}/icons/hicolor/16x16@2/apps/org.orbylis.installer.svg
%{_datadir}/icons/hicolor/24x24/apps/org.orbylis.installer.svg
%{_datadir}/icons/hicolor/24x24@2/apps/org.orbylis.installer.svg
%{_datadir}/icons/hicolor/32x32/apps/org.orbylis.installer.svg
%{_datadir}/icons/hicolor/32x32@2/apps/org.orbylis.installer.svg
%{_datadir}/icons/hicolor/48x48/apps/org.orbylis.installer.svg
%{_datadir}/icons/hicolor/48x48@2/apps/org.orbylis.installer.svg
%{_datadir}/icons/hicolor/64x64/apps/org.orbylis.installer.svg
%{_datadir}/icons/hicolor/64x64@2/apps/org.orbylis.installer.svg
%{_datadir}/icons/hicolor/128x128/apps/org.orbylis.installer.svg
%{_datadir}/icons/hicolor/128x128@2/apps/org.orbylis.installer.svg
%{_datadir}/metainfo/org.orbylis.installer.metainfo.xml
%{_datadir}/polkit-1/actions/org.orbylis.installer.policy
%{_datadir}/wayland-sessions/installer.desktop

%changelog
%autochangelog
