#!/bin/sh
# Build cmod/consumer, a program that uses llvm-tblgen as a host build
# dependency (README.md), in a new directory, run it, and check that a
# second build does nothing. By default the dependency is this repository,
# by path. With CONSUMER_DEP=git it is the published cmod-support branch,
# fetched by cmod as a user's project fetches it, with the
# [security] build_tools consent the README shows.
#
# usage: [CONSUMER_DEP=git] cmod/consumer.sh <work dir> [<compiler>]
set -eu
[ $# -ge 1 ] || { echo "usage: $0 <work dir> [<compiler>]" >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/.." && pwd)
case $(uname -s) in MINGW*|MSYS*|CYGWIN*) repo=$(cygpath -m "$repo") ;; esac
compiler=${2:+compiler = \"$2\"}
url=https://github.com/cmod-ecosystem/llvm-tblgen
if [ "${CONSUMER_DEP:-path}" = git ]; then
  dep="{ git = \"$url\", branch = \"cmod-support\" }"
else
  dep="{ path = \"$repo\" }"
fi
mkdir -p "$1" && cd "$1"
cp -R "$here/consumer/src" .
sed -e "s|@DEP@|$dep|" -e "s|@COMPILER@|$compiler|" \
  "$here/consumer/cmod.toml.in" > cmod.toml
if [ "${CONSUMER_DEP:-path}" = git ]; then
  printf '\n[security]\nbuild_tools = ["%s"]\n' "$url" >> cmod.toml
fi
cmod build
out=$(./build/debug/consumer | tr -d '\r')
echo "$out"
[ "$out" = "abs=1 acos=2 num_intrinsics=13938" ] || { echo "unexpected output" >&2; exit 1; }
cmod --locked build 2>&1 | tee second.log
if grep -E "Compiled|Linked|Generated" second.log; then echo "second build did work" >&2; exit 1; fi
echo "consumer ok"
