#!/bin/sh
# Build the macOS package of ooSQLite: one zip, universal (arm64 and x86_64),
# laid out as the ooRexx5 folder of ooRexx's .dmg, into which it installs:
#
#   ooSQLite-<version>-macos.arm64.x86_64/
#     bin/ooSQLite.cls  bin/oosqlite3  lib/liboosqlite.dylib
#     share/ooSQLite/doc/      README.md, LICENSE, NOTICE (and the manual)
#     share/ooSQLite/samples/  the examples
#     install.sh  README.txt
#
#   scripts/make-macos-zip.sh <arm64 bin/macos> <x86_64 bin/macos> [<output dir>]
#
# The two folders are what "make -f Makefile.mac all" left in bin/macos on
# each architecture; lipo joins the library and the shell.  Runs on macOS.
set -eu
[ $# -ge 2 ] || { echo "usage: $0 <arm64 dir> <x86_64 dir> [<output dir>]" >&2; exit 2; }
arm=$1
x86=$2
here=$(cd "$(dirname "$0")/.." && pwd)
out=$(cd "${3:-$here}" && pwd)
ver=$(sed -n 's/^OOSQLITE_VER_STR="\([0-9.]*\)"/\1/p' "$here/src/ooSQLite.ver")
minrev=$(sed -n 's/^minimumRevision *= *\([0-9]*\).*/\1/p' "$here/src/rexx/ooSQLite.cls" | head -1)
name=ooSQLite-$ver-macos.arm64.x86_64
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
top=$work/$name
mkdir -p "$top/bin" "$top/lib" "$top/share/ooSQLite/doc"

lipo -create "$arm/liboosqlite.dylib" "$x86/liboosqlite.dylib" -output "$top/lib/liboosqlite.dylib"
lipo -create "$arm/oosqlite3" "$x86/oosqlite3" -output "$top/bin/oosqlite3"
# Set the modes here: build artifacts passed between jobs lose them.
chmod 0755 "$top/bin/oosqlite3" "$top/lib/liboosqlite.dylib"
cp "$arm/ooSQLite.cls" "$top/bin/"
cp "$here/README.md" "$here/LICENSE" "$here/NOTICE" "$top/share/ooSQLite/doc/"
[ -f "$here/doc/oosqlite.pdf" ] && cp "$here/doc/oosqlite.pdf" "$top/share/ooSQLite/doc/"
git -C "$here" archive --format=tar --prefix=samples/ HEAD:examples | tar -x -C "$top/share/ooSQLite"

cat > "$top/install.sh" <<'EOF'
#!/bin/sh
# Install ooSQLite into an ooRexx 5 folder (the ooRexx5 of ooRexx's .dmg):
#
#   ./install.sh [<ooRexx5 folder>]
#
# Without an argument, the folder of the rexx found in the PATH.  The files are
# copied one by one into its bin, lib and share folders (dragging the folders
# in Finder would replace ooRexx's own), and the quarantine attribute that
# macOS sets on downloaded files is removed from them.
set -eu
src=$(cd "$(dirname "$0")" && pwd)
if [ $# -ge 1 ]; then
  home=$1
else
  rexx=$(command -v rexx) || { echo "rexx is not in the PATH: give the ooRexx5 folder" >&2; exit 1; }
  home=$(cd "$(dirname "$rexx")/.." && pwd -P)
fi
[ -x "$home/bin/rexx" ] && [ -d "$home/lib" ] || { echo "$home is not an ooRexx folder (bin/rexx, lib)" >&2; exit 1; }
cp -f "$src/bin/ooSQLite.cls" "$src/bin/oosqlite3" "$home/bin/"
cp -f "$src/lib/liboosqlite.dylib" "$home/lib/"
rm -rf "$home/share/ooSQLite"
mkdir -p "$home/share"
cp -R "$src/share/ooSQLite" "$home/share/"
for f in "$home/bin/ooSQLite.cls" "$home/bin/oosqlite3" "$home/lib/liboosqlite.dylib" "$home/share/ooSQLite"; do
  xattr -dr com.apple.quarantine "$f" 2>/dev/null || true
done
echo "ooSQLite installed in $home"
EOF
chmod 0755 "$top/install.sh"

cat > "$top/README.txt" <<EOF
ooSQLite $ver for macOS (arm64 and x86_64)

It needs ooRexx 5.3.0 r$minrev or later, installed from ooRexx's .dmg: the
ooRexx5 folder, in /Applications or elsewhere, with its bin folder in the PATH.

To install, from a terminal, in this folder:

  ./install.sh                     into the ooRexx of the rexx in the PATH
  ./install.sh /Applications/ooRexx5

It copies ooSQLite.cls and oosqlite3 into bin, liboosqlite.dylib into lib, and
the documentation and the examples into share/ooSQLite.  If macOS refuses to
run install.sh (a downloaded file), first:

  xattr -dr com.apple.quarantine .

To uninstall, remove those files: bin/ooSQLite.cls, bin/oosqlite3,
lib/liboosqlite.dylib and the folder share/ooSQLite.

https://github.com/JosepMariaBlasco/oosqlite
EOF

(cd "$work" && zip -qry "$out/$name.zip" "$name")
echo "$out/$name.zip"
