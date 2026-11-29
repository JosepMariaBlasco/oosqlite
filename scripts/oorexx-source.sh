#!/bin/sh
# Export ooRexx's source from Subversion (oorexx/code-0, main/trunk) at the
# revision the CI pins (OOREXX_REV in .github/workflows/ci.yml), ready for
# scripts/oorexx-build.sh, for when SourceForge has no build of that revision
# (its build machine was down in November 2026).  Needs svn.
#
#   scripts/oorexx-source.sh <dir>
#
# An export has no working copy, so CMake cannot ask Subversion for the
# revision and would build "r0", which ooSQLite.cls refuses.  The revision is
# written to <dir>/ORX_BLD_LVL, and scripts/oorexx-build.sh gives it to CMake
# (-DORX_BLD_LVL, ooRexx r13703 or later).
set -eu
[ $# -eq 1 ] || { echo "usage: $0 <dir>" >&2; exit 2; }
dir=$1
here=$(cd "$(dirname "$0")/.." && pwd)
rev=$(sed -n 's/^ *OOREXX_REV: *"\{0,1\}\([0-9]*\)"\{0,1\} *$/\1/p' "$here/.github/workflows/ci.yml" | head -1)
[ -n "$rev" ] || { echo "OOREXX_REV not found in ci.yml" >&2; exit 1; }
rm -rf "$dir"
svn export -q -r "$rev" https://svn.code.sf.net/p/oorexx/code-0/main/trunk "$dir"
echo "$rev" > "$dir/ORX_BLD_LVL"
echo "ooRexx r$rev exported to $dir" >&2
