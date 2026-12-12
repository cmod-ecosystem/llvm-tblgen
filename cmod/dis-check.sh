#!/bin/sh
# Check a built llvm-dis, and the TargetParser tables its build generated,
# against those of the tools CMake builds from upstream llvm-project 19.1.7
# (Release):
#   - llvm-dis's output for every .bc file in llvm/test/Bitcode (upstream's
#     own inputs, bitcode written by LLVM versions back to 3.x); those the
#     reference fails on (invalid inputs) must fail here too;
#   - ARM, AArch64 and RISC-V TargetParserDef.inc, from <generated dir>.
# Inputs/PR23310.bc is disassembled but not compared: upstream's own
# llvm-dis prints the intrinsics its auto-upgrade declares in an order that
# changes from run to run.
#
# usage: cmod/dis-check.sh <llvm-dis> <generated dir> [<work dir>]
#        cmod/dis-check.sh --record <llvm-dis> <generated dir>   (writes the sums)
#
# Runs from a directory where llvm/ is the repository's, with relative
# paths, so outputs hold no absolute path ("; ModuleID = 'llvm/test/...'").
set -u
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/.." && pwd)
record=0
[ "${1:-}" = --record ] && { record=1; shift; }
[ $# -ge 2 ] || { echo "usage: $0 [--record] <llvm-dis> <generated dir> [<work dir>]" >&2; exit 2; }
dis=$1; gen=$2
case $dis in /*) ;; *) dis=$(pwd)/$dis ;; esac
case $gen in /*) ;; *) gen=$(pwd)/$gen ;; esac
work=${3:-$(mktemp -d "${TMPDIR:-/tmp}/dis-check.XXXXXX")}
mkdir -p "$work/out" && work=$(cd "$work" && pwd) || exit 2
rm -f "$work/llvm" && ln -s "$root/llvm" "$work/llvm" || exit 2
cd "$work" || exit 2

for t in ARM AArch64 RISCV; do
  cp "$gen/llvm/TargetParser/${t}TargetParserDef.inc" out/ || { echo "FAIL  no ${t}TargetParserDef.inc in $gen"; exit 1; }
done
: > failed.txt
for f in llvm/test/Bitcode/*.bc llvm/test/Bitcode/Inputs/*.bc; do
  name=$(echo "$f" | sed 's#^llvm/test/Bitcode/##; s#/#_#g').ll
  "$dis" "$f" -o "out/$name" 2>/dev/null || { echo "$f" >> failed.txt; rm -f "out/$name"; continue; }
  case $f in */Inputs/PR23310.bc) rm -f "out/$name" ;; esac
done
if command -v sha256sum >/dev/null 2>&1; then sum="sha256sum"; else sum="shasum -a 256"; fi
# Hashed without carriage returns: llvm-dis writes text, CRLF on Windows
(cd out && for f in *; do
  printf '%s  %s\n' "$(tr -d '\r' < "$f" | $sum | cut -d' ' -f1)" "$f"
done | LC_ALL=C sort -k2) > sums.txt
LC_ALL=C sort -o failed.txt failed.txt
if [ $record -eq 1 ]; then
  cp sums.txt "$here/DIS-SHA256SUMS" && cp failed.txt "$here/DIS-FAILS"
  echo "recorded $(wc -l < sums.txt) sums, $(wc -l < failed.txt) failing inputs"
  exit 0
fi
fail=0
if ! diff -u "$here/DIS-FAILS" failed.txt; then echo "FAIL  the inputs llvm-dis rejects differ"; fail=1; fi
if ! diff -u "$here/DIS-SHA256SUMS" sums.txt; then echo "FAIL  outputs differ from CMake's"; fail=1; fi
[ $fail -eq 0 ] && echo "all $(wc -l < sums.txt | tr -d ' ') outputs match CMake's llvm-dis 19.1.7, and the same $(wc -l < failed.txt | tr -d ' ') inputs are rejected"
exit $fail
