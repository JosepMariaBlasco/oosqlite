#!/bin/sh
# Export ooRexx's source (oorexx/code-0, main/trunk) from Subversion, ready for
# scripts/oorexx-build.sh, together with ooRexx's test framework (the
# ooRexxUnit files of test/trunk) that runs the suite.  Needs svn.
#
#   scripts/oorexx-source.sh <dir>
#
# While ooRexx 5.3.0 is in alpha, ooSQLite builds main/trunk at its newest
# revision and takes the framework from the newest test/trunk: nothing is
# pinned.  OOREXX_REV and OOTEST_REV choose other revisions (a run started by
# hand, a bisection); each is a revision of the repository or HEAD.
#
# Writes:
#   <dir>/main          main/trunk
#   <dir>/framework     OOREXXUNIT.CLS, ooTest.frm and worker.rex of test/trunk
#   <dir>/main/ORX_BLD_LVL   the build level (see below)
#   <dir>/REVISIONS     one line naming both revisions, for logs and reports
#
# An export has no working copy, so CMake cannot ask Subversion for the
# revision and would build "r0", which ooSQLite.cls refuses (and the Rexx
# Parser too).  The level is main/trunk's last changed revision at the one
# asked for, as a checkout would show it; scripts/oorexx-build.sh gives it to
# CMake (-DORX_BLD_LVL).
set -eu
[ $# -eq 1 ] || { echo "usage: $0 <dir>" >&2; exit 2; }
dir=$1
svn=https://svn.code.sf.net/p/oorexx/code-0
retry() {   # SourceForge's Subversion fails now and then
  n=1
  until "$@"; do
    [ $n -ge 3 ] && return 1
    n=$((n + 1)); sleep 10
  done
}
rev=${OOREXX_REV:-HEAD}
[ "$rev" = HEAD ] && rev=$(retry svn info "$svn" --show-item revision)
level=$(retry svn info -r "$rev" "$svn/main/trunk" --show-item last-changed-revision)
trev=${OOTEST_REV:-HEAD}
[ "$trev" = HEAD ] && trev=$rev
tlevel=$(retry svn info -r "$trev" "$svn/test/trunk" --show-item last-changed-revision)
rm -rf "$dir"
mkdir -p "$dir/framework"
retry svn export -q -r "$rev" "$svn/main/trunk" "$dir/main"
echo "$level" > "$dir/main/ORX_BLD_LVL"
for f in framework/OOREXXUNIT.CLS ooTest.frm worker.rex; do
  retry svn export -q --force -r "$trev" "$svn/test/trunk/$f" "$dir/framework/$(basename "$f")"
done
echo "ooRexx main/trunk r$level, test/trunk r$tlevel (repository r$rev)" > "$dir/REVISIONS"
cat "$dir/REVISIONS" >&2
