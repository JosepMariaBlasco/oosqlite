#!/bin/sh
# Build the Windows installer of ooSQLite (NSIS) from what
# "nmake /F Makefile.win all" left in bin\windows:
#
#   scripts/make-nsis.sh [<output dir>]      (default: the top of the repository)
#
# The version comes from src/ooSQLite.ver, and the minimum revision of ooRexx
# from src/rexx/ooSQLite.cls (minimumRevision), so that the installer refuses
# the same ooRexx that the package would.  The installer is x86_64, as the
# ooRexx it goes into.  Needs makensis (NSIS 3) in the PATH; on Windows, run it
# from Git Bash.  makensis also runs on Linux, which checks the script.
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
out=$(cd "${1:-$here}" && pwd)
for f in oosqlite.dll ooSQLite.cls ooSQLite3.exe; do
  [ -f "$here/bin/windows/$f" ] || { echo "bin/windows/$f not found: nmake /F Makefile.win all" >&2; exit 1; }
done
ver=$(sed -n 's/^OOSQLITE_VER_STR="\([0-9.]*\)"/\1/p' "$here/src/ooSQLite.ver")
short=$(echo "$ver" | cut -d. -f1-3)
minrev=$(sed -n 's/^minimumRevision *= *\([0-9]*\).*/\1/p' "$here/src/rexx/ooSQLite.cls" | head -1)
[ -n "$ver" ] && [ -n "$minrev" ] || { echo "version or minimum revision not found" >&2; exit 1; }
if command -v cygpath >/dev/null 2>&1; then
  root=$(cygpath -w "$here"); bindir=$(cygpath -w "$here/bin/windows"); sw=/
else
  root=$here; bindir=$here/bin/windows; sw=-
fi
cd "$here/install/platform/windows"
# Git Bash would take /DVERSION=... for a path: no conversion of arguments.
MSYS2_ARG_CONV_EXCL='*' makensis -V2 "${sw}DVERSION=$ver" "${sw}DSHORTVERSION=$short" \
  "${sw}DROOTDIR=$root" "${sw}DOUTDIR=$bindir" "${sw}DCPU=x86_64" "${sw}DMINREV=$minrev" \
  ooSQLite.nsi >&2
exe=ooSQLite-$ver-x86_64.exe
[ "$out" = "$PWD" ] || mv -f "$exe" "$out/"
echo "$out/$exe"
