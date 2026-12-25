%define _binary_payload w2.gzdio
Name: supertux2
Version: 0.6.3
Release: 3
Summary: SuperTux platform game with landscape touch controls
License: GPLv3+ and LGPLv2+ and BSD and Boost
URL: https://www.supertux.org/
# La libopenal bundle (OpenAL Soft 1.23.1, backend PulseAudio) n'a plus
# besoin de libsndio : elle dlopen libpulse.so.0 fourni par le téléphone
# (permission Sailjail "Audio").
BuildRequires: desktop-file-utils
%description
SuperTux 0.6.3 for Sailfish OS with SDL2, touch controls and OpenAL audio.
%prep
%build
# Cross-built by the local Makefile before invoking sfdk.
test -x supertux2
# The menu level ships as a template; upstream CMake substitutes the logo
# sprite name. Do the same here (0.6.3 is a release, so logo_final.sprite).
sed 's/@LOGO_FILE@/logo_final.sprite/g' \
  game/data/levels/misc/menu.stl.in > game/data/levels/misc/menu.stl
%install
install -Dm755 supertux2 %{buildroot}/usr/bin/supertux2
desktop-file-validate supertux2.desktop
install -Dm644 supertux2.desktop %{buildroot}/usr/share/applications/supertux2.desktop
d=%{buildroot}/usr/share/supertux2
mkdir -p $d/lib
cp -r game/data/. $d/
find "$d" -type f -exec chmod 644 {} +
cp -L private/*.so.* $d/lib/
for n in 86 108 128 172; do
 install -Dm644 icons/${n}x${n}/supertux2.png %{buildroot}/usr/share/icons/hicolor/${n}x${n}/apps/supertux2.png
done
%files
%license game/LICENSE.txt notices
/usr/bin/supertux2
/usr/share/supertux2
/usr/share/applications/supertux2.desktop
/usr/share/icons/hicolor/*/apps/supertux2.png
