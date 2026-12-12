#!/bin/sh
# Check a built llvm-as against the one CMake builds from upstream
# llvm-project 19.1.7 (Release): for every .ll file in upstream's
# llvm/test/Assembler, Bitcode, Verifier and Feature directories,
#   - the bitcode llvm-as writes must be byte for byte the reference's, and
#     the inputs the reference rejects (invalid IR) must be rejected here too;
#   - that bitcode, disassembled by the llvm-dis given, must print as the
#     reference llvm-dis prints the reference bitcode.
#
# usage: cmod/as-check.sh <llvm-as> <llvm-dis> [<work dir>]
#        cmod/as-check.sh --record <llvm-as> <llvm-dis>   (writes the sums)
#
# Runs from a directory where llvm/ is the repository's, with relative
# paths, so outputs hold no absolute path (the module's source_filename).
set -u
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/.." && pwd)
record=0
[ "${1:-}" = --record ] && { record=1; shift; }
[ $# -ge 2 ] || { echo "usage: $0 [--record] <llvm-as> <llvm-dis> [<work dir>]" >&2; exit 2; }
as=$1; dis=$2
case $as in /*) ;; *) as=$(pwd)/$as ;; esac
case $dis in /*) ;; *) dis=$(pwd)/$dis ;; esac
work=${3:-$(mktemp -d "${TMPDIR:-/tmp}/as-check.XXXXXX")}
mkdir -p "$work/out" && work=$(cd "$work" && pwd) || exit 2
# Only llvm/test: Git Bash's ln -s copies, and llvm/ holds the build outputs
rm -rf "$work/llvm" && mkdir "$work/llvm" && ln -s "$root/llvm/test" "$work/llvm/test" || exit 2
cd "$work" || exit 2

: > failed.txt
for f in $(find llvm/test/Assembler llvm/test/Bitcode llvm/test/Verifier llvm/test/Feature -name '*.ll' | LC_ALL=C sort); do
  name=$(echo "$f" | sed 's#^llvm/test/##; s#/#_#g')
  "$as" "$f" -o "out/$name.bc" 2>/dev/null || { echo "$f" >> failed.txt; rm -f "out/$name.bc"; continue; }
  "$dis" "out/$name.bc" -o "out/$name.dis" 2>/dev/null || echo "$f (llvm-dis)" >> failed.txt
done
if command -v sha256sum >/dev/null 2>&1; then sum="sha256sum"; else sum="shasum -a 256"; fi
# The bitcode is hashed as it is; llvm-dis's text without carriage returns
(cd out && for f in *; do
  case $f in *.dis) h=$(tr -d '\r' < "$f" | $sum | cut -d' ' -f1) ;; *) h=$($sum < "$f" | cut -d' ' -f1) ;; esac
  printf '%s  %s\n' "$h" "$f"
done | LC_ALL=C sort -k2) > sums.txt
LC_ALL=C sort -o failed.txt failed.txt
if [ $record -eq 1 ]; then
  cp sums.txt "$here/AS-SHA256SUMS" && cp failed.txt "$here/AS-FAILS"
  echo "recorded $(wc -l < sums.txt) sums, $(wc -l < failed.txt) failing inputs"
  exit 0
fi
fail=0
if ! diff -u "$here/AS-FAILS" failed.txt; then echo "FAIL  the inputs llvm-as rejects differ"; fail=1; fi
if ! diff -u "$here/AS-SHA256SUMS" sums.txt; then echo "FAIL  outputs differ from CMake's"; fail=1; fi
[ $fail -eq 0 ] && echo "all $(wc -l < sums.txt | tr -d ' ') outputs match CMake's llvm-as and llvm-dis 19.1.7, and the same $(wc -l < failed.txt | tr -d ' ') inputs are rejected"
exit $fail
