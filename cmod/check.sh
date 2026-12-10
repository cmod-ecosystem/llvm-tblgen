#!/bin/sh
# Check a built llvm-tblgen against the outputs of the tool CMake builds from
# upstream llvm-project 19.1.7 (Release). The seven generated files do not
# depend on the platform. Five of the depfiles do: on Windows, LLVM joins an
# include directory and the file it finds there with a backslash
# ("llvm/include\llvm/IR/Intrinsics.td"), so Windows has its own sums,
# those of CMake's MSVC build (cmod/SHA256SUMS.windows).
#
# usage: cmod/check.sh <llvm-tblgen> [<work dir>]
#
# Runs the seven commands below with repository-relative paths, so outputs and
# depfiles hold no absolute path, then compares all 14 files with the SHA-256
# sums CMake's tool produced (cmod/SHA256SUMS). Exit status 0 iff all match.
set -u
[ $# -ge 1 ] || { echo "usage: $0 <llvm-tblgen> [<work dir>]" >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/.." && pwd)
tblgen=$1
case $tblgen in /*) ;; *) tblgen=$(pwd)/$tblgen ;; esac
work=${2:-$(mktemp -d "${TMPDIR:-/tmp}/tblgen-check.XXXXXX")}
mkdir -p "$work" && work=$(cd "$work" && pwd) || exit 2
rm -f "$work/llvm" && ln -s "$root/llvm" "$work/llvm" || exit 2
cd "$work" || exit 2

IR="-I llvm/include/llvm/IR -I llvm/include"
CG="-I llvm/include/llvm/CodeGen -I llvm/include"
A64="-I llvm/lib/Target/AArch64 -I llvm/include -I llvm/lib/Target"
fail=0
run() {
  name=$1; shift
  # shellcheck disable=SC2068
  "$tblgen" $@ -o "$name" -d "$name.d" || { echo "FAIL  $name (exit $?)"; fail=1; }
}
run IntrinsicEnums.inc -gen-intrinsic-enums $IR llvm/include/llvm/IR/Intrinsics.td
run IntrinsicsAArch64.h -gen-intrinsic-enums -intrinsic-prefix=aarch64 $IR llvm/include/llvm/IR/Intrinsics.td
run IntrinsicImpl.inc -gen-intrinsic-impl $IR llvm/include/llvm/IR/Intrinsics.td
run GenVT.inc -gen-vt $CG llvm/include/llvm/CodeGen/ValueTypes.td
run Attributes.inc -gen-attrs $IR llvm/include/llvm/IR/Attributes.td
run AArch64GenRegisterInfo.inc -gen-register-info $A64 llvm/lib/Target/AArch64/AArch64.td
run AArch64GenSubtargetInfo.inc -gen-subtarget $A64 llvm/lib/Target/AArch64/AArch64.td

if command -v sha256sum >/dev/null 2>&1; then sum="sha256sum"; else sum="shasum -a 256"; fi
case $(uname -s) in
  MINGW*|MSYS*|CYGWIN*) sums="$here/SHA256SUMS.windows" ;;
  *) sums="$here/SHA256SUMS" ;;
esac
$sum -c "$sums" || fail=1
[ $fail -eq 0 ] && echo "all 14 outputs match CMake's llvm-tblgen 19.1.7"
exit $fail
