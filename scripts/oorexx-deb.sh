#!/bin/sh
# Build ooRexx's own .deb (package "oorexx", under /usr/local) from the source
# exported by scripts/oorexx-source.sh (its main folder), the way SourceForge's
# builds are made: CMake with BUILD_DEB, then CPack.  Used by release.yml, so
# that ooSQLite's .deb, which depends on "oorexx", is installed over the
# ooRexx package a user has.  Ubuntu; needs cmake, a C++ compiler and dpkg.
#
#   scripts/oorexx-deb.sh <source dir> <output dir>
#
# Prints the path of the .deb.
set -eu
[ $# -eq 2 ] || { echo "usage: $0 <source dir> <output dir>" >&2; exit 2; }
src=$1
mkdir -p "$2"
out=$(cd "$2" && pwd)
build="$src-deb"
[ -f "$src/ORX_BLD_LVL" ] || { echo "$src/ORX_BLD_LVL not found: export with scripts/oorexx-source.sh" >&2; exit 1; }
level=$(cat "$src/ORX_BLD_LVL")
dist=$(. /etc/os-release && echo "$ID$VERSION_ID" | tr -d .)
rm -rf "$build"
cmake -S "$src" -B "$build" -DCMAKE_BUILD_TYPE=Release -DORX_BLD_LVL="$level" \
  -DCMAKE_INSTALL_PREFIX=/usr/local -DBUILD_DEB=ON -DOS_DIST="$dist" >&2
cmake --build "$build" -j "$(nproc)" >&2
(cd "$build" && cpack -G DEB >&2)
deb=$(ls "$build"/oorexx-*.deb | head -1)
cp "$deb" "$out/"
echo "$out/$(basename "$deb")"
