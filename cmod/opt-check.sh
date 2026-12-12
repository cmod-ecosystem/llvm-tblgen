#!/bin/sh
# Check a built opt against the one CMake builds from upstream llvm-project
# 19.1.7 (Release, AArch64 the only target, as llvm/cmod.toml configures):
# for every .ll file at the top of the llvm/test/Transforms directories this
# repository has, the module `opt -O2 -S` prints must be the reference's,
# and the inputs the reference rejects must be rejected here too (two, on
# which upstream's opt -O2 crashes; their own tests run one pass). The 20
# AArch64 tables llvm-tblgen generated for the build (AArch64Gen*.inc, from
# the <aarch64 dir>s) and OMP.h.inc and OMP.inc (from <include dir>/llvm/
# Frontend/OpenMP) must be CMake's too.
#
# The reference is CMake's build on the same platform: opt folds calls to
# math functions (sin, pow, ...) with the host's own math library, whose
# last bits differ from one C library to another, and with MSVC CMake has
# llvm-tblgen write string tables as arrays of characters
# (--long-string-literals=0), which changes four AArch64 tables (see
# llvm/lib/Target/AArch64/CommonTableGen/cmod.toml). The sums come from CMake
# (.github/workflows/cmake-reference.yml): cmod/OPT-SHA256SUMS on Linux,
# and on macOS and Windows the same sums with the lines of
# cmod/OPT-SHA256SUMS.macos or cmod/OPT-SHA256SUMS.windows, where there is
# one, in place of those for the same files.
#
# usage: cmod/opt-check.sh <opt> <include dir> <aarch64 dir>...
#        cmod/opt-check.sh --record <opt> <include dir> <aarch64 dir>...   (writes the sums)
# OPT_CHECK_WORK names the work directory (default: a new one in TMPDIR).
#
# Runs from a directory where llvm/test is the repository's, with relative
# paths, so outputs hold no absolute path (the module's source_filename).
set -u
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/.." && pwd)
record=0
[ "${1:-}" = --record ] && { record=1; shift; }
[ $# -ge 3 ] || { echo "usage: $0 [--record] <opt> <include dir> <aarch64 dir>..." >&2; exit 2; }
opt=$1; inc=$2; shift 2
case $opt in /*) ;; *) opt=$(pwd)/$opt ;; esac
case $inc in /*) ;; *) inc=$(pwd)/$inc ;; esac
work=${OPT_CHECK_WORK:-$(mktemp -d "${TMPDIR:-/tmp}/opt-check.XXXXXX")}
mkdir -p "$work/out" && work=$(cd "$work" && pwd) || exit 2
for d in "$@"; do
  cp "$d"/AArch64Gen*.inc "$work/out/" 2>/dev/null || { echo "FAIL  no AArch64Gen*.inc in $d"; exit 1; }
done
# Only llvm/test: Git Bash's ln -s copies, and llvm/ holds the build outputs
rm -rf "$work/llvm" && mkdir "$work/llvm" && ln -s "$root/llvm/test" "$work/llvm/test" || exit 2
cd "$work" || exit 2

n=$(ls out/AArch64Gen*.inc | wc -l)
[ "$n" -eq 20 ] || { echo "FAIL  $n AArch64Gen*.inc, not 20"; exit 1; }
for f in OMP.h.inc OMP.inc; do
  cp "$inc/llvm/Frontend/OpenMP/$f" out/ || { echo "FAIL  no $f in $inc/llvm/Frontend/OpenMP"; exit 1; }
done
: > failed.txt
for f in $(find llvm/test/Transforms -mindepth 2 -maxdepth 2 -name '*.ll' | LC_ALL=C sort); do
  name=$(echo "$f" | sed 's#^llvm/test/Transforms/##; s#/#_#g')
  "$opt" -O2 -S "$f" -o "out/$name" 2>/dev/null || { echo "$f" >> failed.txt; rm -f "out/$name"; }
done
if command -v sha256sum >/dev/null 2>&1; then sum="sha256sum"; else sum="shasum -a 256"; fi
# Hashed without carriage returns: opt -S and llvm-tblgen write text, CRLF
# on Windows
(cd out && for f in *; do
  printf '%s  %s\n' "$(tr -d '\r' < "$f" | $sum | cut -d' ' -f1)" "$f"
done | LC_ALL=C sort -k2) > sums.txt
LC_ALL=C sort -o failed.txt failed.txt
if [ $record -eq 1 ]; then
  cp sums.txt "$here/OPT-SHA256SUMS" && cp failed.txt "$here/OPT-FAILS"
  echo "recorded $(wc -l < sums.txt) sums, $(wc -l < failed.txt) failing inputs"
  exit 0
fi
case $(uname -s) in
  Darwin) platform=macos ;;
  MINGW*|MSYS*|CYGWIN*) platform=windows ;;
  *) platform= ;;
esac
over=$here/OPT-SHA256SUMS${platform:+.$platform}
if [ -n "$platform" ] && [ -f "$over" ]; then
  awk 'NR == FNR { h[$2] = $1; next } { print (($2 in h) ? h[$2] : $1) "  " $2 }' \
    "$over" "$here/OPT-SHA256SUMS" > expected.txt
else
  cp "$here/OPT-SHA256SUMS" expected.txt
fi
fail=0
if ! diff -u "$here/OPT-FAILS" failed.txt; then echo "FAIL  the inputs opt rejects differ"; fail=1; fi
if ! diff -u expected.txt sums.txt; then echo "FAIL  outputs differ from CMake's"; fail=1; fi
[ $fail -eq 0 ] && echo "all $(wc -l < sums.txt | tr -d ' ') outputs (opt -O2's and the 22 tables) match CMake's 19.1.7, and the same $(wc -l < failed.txt | tr -d ' ') inputs are rejected"
exit $fail
