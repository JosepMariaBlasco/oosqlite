#!/bin/sh
# Build ooRexx from the source exported by scripts/oorexx-source.sh (its main
# folder) and install it in <prefix>, a portable Rexx home: bin, include and lib on Linux and macOS;
# the programs in <prefix> and the headers and import libraries in <prefix>/api
# on Windows, which Makefile.win also looks in.  On Windows, run it from a
# shell with the MSVC environment; Ninja, which comes with Visual Studio,
# builds in parallel, and NMake is the fallback.
#
#   scripts/oorexx-build.sh <source dir> <prefix>
set -eu
[ $# -eq 2 ] || { echo "usage: $0 <source dir> <prefix>" >&2; exit 2; }
src=$1
prefix=$2
build="$src-build"
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*)
    if command -v ninja >/dev/null 2>&1; then generator=Ninja; else generator="NMake Makefiles"; fi ;;
  *) generator="Unix Makefiles" ;;
esac
[ -f "$src/ORX_BLD_LVL" ] || { echo "$src/ORX_BLD_LVL not found: export with scripts/oorexx-source.sh" >&2; exit 1; }
level=$(cat "$src/ORX_BLD_LVL")
jobs=$(getconf _NPROCESSORS_ONLN 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 2)
rm -rf "$build"
cmake -S "$src" -B "$build" -G "$generator" -DCMAKE_BUILD_TYPE=Release \
  -DORX_BLD_LVL="$level" -DCMAKE_INSTALL_PREFIX="$prefix" >&2
case "$generator" in
  Ninja|"NMake Makefiles") cmake --build "$build" >&2 ;;   # Ninja is parallel itself
  *) cmake --build "$build" -j "$jobs" >&2 ;;
esac
cmake --install "$build" >&2
echo "$prefix"
