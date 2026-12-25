#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p private notices
for lib in boost_filesystem.so.1.74.0 physfs.so.1 bsd.so.0 md.so.0; do
  cp -L "sysroot/usr/lib/aarch64-linux-gnu/lib$lib" private/
done
# NB: libopenal.so.1 n'est PAS copié ici : private/ contient la build
# OpenAL Soft 1.23.1 avec backend PulseAudio (build-openal-pulse.sh), qui
# remplace la lib du sysroot (backend sndio seul). libsndio devient inutile.
for pkg in libboost-filesystem1.74.0 libopenal1 libphysfs1 libbsd0 libmd0; do
  cp "sysroot/usr/share/doc/$pkg/copyright" "notices/$pkg.txt"
done
cp game/external/tinygettext/LICENSE.md notices/tinygettext.md
cp game/external/sexp-cpp/LICENSE.txt notices/sexp-cpp.txt
cp game/external/squirrel/COPYRIGHT notices/squirrel.txt
cp game/external/SDL_ttf/COPYING.txt notices/SDL_ttf.txt
for n in 86 108 128 172; do
  mkdir -p "icons/${n}x${n}"
  convert game/data/images/engine/icons/supertux-256x256.png -resize "${n}x${n}" "icons/${n}x${n}/supertux2.png"
done
