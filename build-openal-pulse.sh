#!/bin/bash
# Cross-build OpenAL Soft with the PulseAudio backend for the SuperTux
# Sailfish port. The libopenal shipped in the Sailfish sysroot only has the
# sndio backend, and the phone has no sndio server (only pulseaudio + ALSA
# devices), so the game is silent. This script produces a libopenal.so.1
# linked against libpulse.so.0 (present on the phone, Sailjail "Audio"
# permission gives the app access to the pulse socket).
#
# Usage: ./build-openal-pulse.sh   (then check private/libopenal.so.1 deps)
set -eu
cd "$(dirname "$0")"
ROOT=$(pwd)
CROSS=$ROOT/cross
SYS=$ROOT/sysroot
CC=$CROSS/usr/bin/aarch64-linux-gnu-gcc-12
CXX=$CROSS/usr/bin/aarch64-linux-gnu-g++-12
export PATH=$CROSS/usr/bin:$CROSS/usr/aarch64-linux-gnu/bin:$PATH
export LD_LIBRARY_PATH=$CROSS/usr/lib/x86_64-linux-gnu:${LD_LIBRARY_PATH:-}
ARCH_FLAGS="--sysroot=$CROSS -B$CROSS/usr/aarch64-linux-gnu/bin/"
WORK=$ROOT/build/openal-pulse

# 1. Source (OpenAL Soft 1.23.1, last before 1.24 rework)
if [ ! -d "$WORK/openal-soft" ]; then
  mkdir -p "$WORK"
  git clone --depth 1 --branch 1.23.1 https://github.com/kcat/openal-soft.git "$WORK/openal-soft"
fi

# 2. PulseAudio headers (arch-independent; the sysroot only has the runtime
#    lib). Extract the Ubuntu libpulse-dev deb without root.
if [ ! -d "$WORK/pulse-prefix" ]; then
  mkdir -p "$WORK/pulse-prefix"
  (cd "$WORK" && apt-get download libpulse-dev 2>/dev/null || \
   apt-get download libpulse-dev libsdl2-dev 2>/dev/null || true)
  for f in "$WORK"/libpulse-dev*.deb; do dpkg-deb -x "$f" "$WORK/pulse-prefix"; done
fi

# 3. Merge a sysroot view cmake can use: cross toolchain sysroot + pulse
#    headers + the target libpulse from the project sysroot.
OA_SYS=$WORK/sysroot
rm -rf "$OA_SYS"; mkdir -p "$OA_SYS/usr/include" "$OA_SYS/usr/lib/aarch64-linux-gnu"
cp -a "$WORK/pulse-prefix/usr/include/pulse" "$OA_SYS/usr/include/" 2>/dev/null || \
  { echo "pulse headers missing"; exit 1; }
# libc/ld headers+libs come from the cross sysroot via ARCH_FLAGS; make the
# pulse library available under both names.
cp -L "$SYS/usr/lib/aarch64-linux-gnu/libpulse.so.0.24.2" "$OA_SYS/usr/lib/aarch64-linux-gnu/libpulse.so.0"
ln -sf libpulse.so.0 "$OA_SYS/usr/lib/aarch64-linux-gnu/libpulse.so"

# 4. CMake toolchain file
cat > "$WORK/toolchain.cmake" <<EOF
set(CMAKE_SYSTEM_NAME Linux)
set(CMAKE_SYSTEM_PROCESSOR aarch64)
set(CMAKE_C_COMPILER $CC)
set(CMAKE_CXX_COMPILER $CXX)
# NB: NE PAS ajouter -isystem $CROSS/usr/aarch64-linux-gnu/include ici :
# avec --sysroot, gcc réécrit les chemins situés sous le sysroot et casse
# include_next (<cmath> → math.h introuvable). --sysroot seul suffit pour
# les en-têtes libc (comme dans le Makefile du jeu). Les en-têtes pulse
# ($OA_SYS/usr/include, hors sysroot) sont passés en -isystem.
set(CMAKE_C_FLAGS_INIT "$ARCH_FLAGS -isystem $OA_SYS/usr/include")
set(CMAKE_CXX_FLAGS_INIT "$ARCH_FLAGS -isystem $OA_SYS/usr/include")
set(CMAKE_FIND_ROOT_PATH $OA_SYS $CROSS $SYS)
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
set(CMAKE_INSTALL_PREFIX $WORK/install)
EOF

# 5. Build: shared library, PulseAudio backend only (no ALSA/OSS/sndio/core
#    audio/wave to keep it lean), no utils/examples/tests.
rm -rf "$WORK/build"   # invalide un cache cmake avec d'anciens flags
cmake -S "$WORK/openal-soft" -B "$WORK/build" \
  -DCMAKE_TOOLCHAIN_FILE="$WORK/toolchain.cmake" \
  -DCMAKE_BUILD_TYPE=Release \
  -DALSOFT_BACKEND_PULSEAUDIO=ON \
  -DALSOFT_BACKEND_ALSA=OFF -DALSOFT_BACKEND_OSS=OFF -DALSOFT_BACKEND_SNDIO=OFF \
  -DALSOFT_BACKEND_CORE=OFF -DALSOFT_BACKEND_WAVE=OFF -DALSOFT_BACKEND_DSOUND=OFF \
  -DALSOFT_BACKEND_WASAPI=OFF -DALSOFT_BACKEND_SOLARIS=OFF -DALSOFT_BACKEND_OSL=OFF \
  -DALSOFT_EXAMPLES=OFF -DALSOFT_UTILS=OFF -DALSOFT_INSTALL=OFF \
  -DALSOFT_BUILD_SHARED=ON -DALSOFT_BUILD_STATIC=OFF \
  -DLIBTYPE=SHARED
cmake --build "$WORK/build" --parallel "$(nproc)"

# 6. Install into private/ (keep the SONAME libopenal.so.1) and verify.
SO=$(find "$WORK/build" -name "libopenal.so.1*" -type f | head -1)
[ -n "$SO" ] || { echo "libopenal.so.1 not found in build tree"; exit 1; }
cp -L "$SO" private/libopenal.so.1
readelf -d private/libopenal.so.1 | grep -E "SONAME|NEEDED"
echo "OK - update stage.sh/spec if the dependency list changed (libsndio can go,"
echo "libpulse.so.0 is provided by the phone)."