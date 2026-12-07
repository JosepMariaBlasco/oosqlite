#!/bin/sh
# Build ooRexx from Subversion and install it, so that a session and the CI
# use the same ooRexx: main/trunk at its newest revision, and the newest
# test/trunk's framework (scripts/oorexx-source.sh; OOREXX_REV and OOTEST_REV
# choose others).  Linux; needs svn, cmake and a C++ compiler.  Run as root.
#
#   scripts/setup-oorexx.sh [<work dir>]
#
# ooRexx goes to OOREXX_PREFIX (/usr/local by default); the framework stays in
# <work dir>/framework (default $TMPDIR/oorexx), to be put on REXX_PATH
# before the tests.  Remove a packaged ooRexx first (dpkg -r oorexx): two
# rexx on the PATH, and two librexx, mix.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
work=${1:-${TMPDIR:-/tmp}/oorexx}
prefix=${OOREXX_PREFIX:-/usr/local}
"$here/oorexx-source.sh" "$work"
"$here/oorexx-build.sh" "$work/main" "$prefix" >/dev/null
ldconfig
rexx -v
cat "$work/REVISIONS"
