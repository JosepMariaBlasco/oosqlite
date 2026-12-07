#!/bin/sh
# Build the Debian package of ooSQLite from what "make -f Makefile.lin all"
# left in bin/linux, for Ubuntu 24.04 (x86_64), next to ooRexx's .deb (package
# oorexx: SourceForge's, or one made by scripts/oorexx-deb.sh), which installs
# under /usr/local:
#
#   /usr/local/lib/liboosqlite.so           the library (::requires ... LIBRARY)
#   /usr/local/bin/ooSQLite.cls             the package, beside ooRexx's .cls
#   /usr/local/bin/oosqlite3                the shell
#   /usr/local/share/doc/oosqlite/          README, LICENSE, NOTICE, examples
#                                           (and the manual, if doc/oosqlite.pdf)
#
#   scripts/make-deb.sh [<output dir>]      (default: the top of the repository)
#
# The version comes from src/ooSQLite.ver.  The package depends on "oorexx",
# whose .deb says 5.3.0 without its revision, so dpkg cannot check the
# minimum revision: ooSQLite.cls does, when it is loaded.  Needs dpkg-dev
# (dpkg-shlibdeps) for the dependencies on the system libraries.
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
out=$(cd "${1:-$here}" && pwd)
bin=$here/bin/linux
for f in liboosqlite.so ooSQLite.cls oosqlite3; do
  [ -f "$bin/$f" ] || { echo "$bin/$f not found: make -f Makefile.lin all" >&2; exit 1; }
done
ver=$(sed -n 's/^OOSQLITE_VER_STR="\([0-9.]*\)"/\1/p' "$here/src/ooSQLite.ver")
[ -n "$ver" ] || { echo "version not found in src/ooSQLite.ver" >&2; exit 1; }
arch=$(dpkg --print-architecture)
pkg="oosqlite_${ver}_$arch"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
root=$work/$pkg
doc=$root/usr/local/share/doc/oosqlite

install -d "$root/DEBIAN" "$root/usr/local/lib" "$root/usr/local/bin" "$doc"
install -m 0644 "$bin/liboosqlite.so" "$root/usr/local/lib/"
install -m 0644 "$bin/ooSQLite.cls" "$root/usr/local/bin/"
install -m 0755 "$bin/oosqlite3" "$root/usr/local/bin/"
strip --strip-unneeded "$root/usr/local/lib/liboosqlite.so" "$root/usr/local/bin/oosqlite3"
install -m 0644 "$here/README.md" "$here/LICENSE" "$here/NOTICE" "$doc/"
[ -f "$here/doc/oosqlite.pdf" ] && install -m 0644 "$here/doc/oosqlite.pdf" "$doc/"
# The examples as they are in the repository, without anything built in them.
git -C "$here" archive --format=tar HEAD examples | tar -x -C "$doc"

# Dependencies on the system libraries, as dpkg-shlibdeps finds them; the
# ooRexx libraries (librexx, librexxapi) belong to the oorexx package, which
# has no shlibs file, so they are left to the "oorexx" dependency.
mkdir -p "$work/debian"
printf 'Source: oosqlite\n\nPackage: oosqlite\nArchitecture: any\n' > "$work/debian/control"
shlibs=$(cd "$work" && dpkg-shlibdeps -O -xoorexx --ignore-missing-info \
           "$root/usr/local/lib/liboosqlite.so" "$root/usr/local/bin/oosqlite3" 2>/dev/null |
         sed -n 's/^shlibs:Depends=//p')
rm -rf "$work/debian"
size=$(du -sk "$root" | cut -f1)

cat > "$root/DEBIAN/control" <<EOF
Package: oosqlite
Version: $ver
Architecture: $arch
Maintainer: Josep Maria Blasco <jmblasc2@users.sourceforge.net>
Installed-Size: $size
Depends: oorexx (>= 5.3.0)${shlibs:+, $shlibs}
Section: interpreters
Priority: optional
Homepage: https://github.com/JosepMariaBlasco/oosqlite
Description: SQLite for Open Object Rexx
 ooSQLite gives ooRexx programs the SQLite database engine, through an
 object-oriented interface (ooSQLiteConnection, ooSQLiteStmt and the other
 classes) and a classic, procedural one (the oosql* routines).  SQLite
 is compiled into the library.  It needs ooRexx 5.3.0, at the revision that
 ooSQLite.cls checks when it is loaded.
EOF
# /usr/local/lib is in the dynamic linker's default path: refresh its cache.
printf '#!/bin/sh\nset -e\nif [ "$1" = configure ]; then ldconfig; fi\n' > "$root/DEBIAN/postinst"
printf '#!/bin/sh\nset -e\nif [ "$1" = remove ]; then ldconfig; fi\n' > "$root/DEBIAN/postrm"
chmod 0755 "$root/DEBIAN/postinst" "$root/DEBIAN/postrm"

dpkg-deb --root-owner-group --build "$root" "$out/$pkg.deb" >&2
echo "$out/$pkg.deb"
