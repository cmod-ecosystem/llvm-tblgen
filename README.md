# llvm-tblgen for cmod

This repository packages LLVM's `llvm-tblgen` code generator so it can be built with
[cmod](https://github.com/satishbabariya/cmod). It contains only the part of LLVM 19.1.7
needed to build the tool, so a git dependency on it clones a few MB instead of the whole
llvm-project history.

- **Upstream:** [llvm-project](https://github.com/llvm/llvm-project) `llvmorg-19.1.7`,
  commit `cd708029e0b2869e80abe31ddb175f7c35361f90`.
- **License:** Apache-2.0 WITH LLVM-exception. See `LICENSE.TXT` and `llvm/LICENSE.TXT`.
  Some bundled components carry their own notices:
  - `llvm/lib/Support/BLAKE3/LICENSE`
  - `llvm/lib/Support/COPYRIGHT.regex`
  - `llvm/include/llvm/Support/LICENSE.TXT`
- **Sources are unmodified.** The first commit imports upstream files byte for byte at
  their upstream paths. Every path, file mode and blob hash in that commit matches
  `git ls-tree` of the upstream commit. Everything added for cmod is in later commits:
  `cmod.toml` manifests, this README, and any glue files, which live in their own paths.

## Contents

The import has 850 files.

| Path | Files | What |
|---|---|---|
| `LICENSE.TXT`, `llvm/LICENSE.TXT` | 2 | License |
| `llvm/lib/Support` | 207 | LLVMSupport, including `Unix/`, `Windows/` and `BLAKE3/` (C, plus the x86-64 `.S` and `.asm` files) |
| `llvm/lib/Demangle`, `llvm/lib/TableGen`, `llvm/lib/CodeGenTypes` | 24 | LLVMDemangle, LLVMTableGen, LLVMCodeGenTypes |
| `llvm/utils/TableGen` | 120 | `llvm-tblgen` and `llvm-min-tblgen`, plus `Basic/` and `Common/` |
| `llvm/include/llvm/{Support,ADT,TableGen,Demangle,CodeGenTypes,Config}` | 336 | Headers of those libraries, plus the `Config/` templates (`config.h.cmake`, `llvm-config.h.cmake`, `abi-breaking.h.cmake`, `*.def.in`) |
| `llvm/include/llvm/{IR,CodeGen}/*.td` | 26 | Inputs to `llvm-min-tblgen` (`ValueTypes.td` for `GenVT.inc`, and the intrinsics and attributes) |
| `llvm/include/llvm/Target/**/*.td` | 13 | Target-independent `.td` files that backends include |
| `llvm/include/llvm/MC`, `TargetParser`, `llvm-c` | 12 | The few headers outside those libraries that the build includes |
| `llvm/lib/Target/AArch64/*.td` | 47 | Real backend input, used to check the built tool |
| `cmake/`, `llvm/cmake/` | 63 | LLVM's CMake modules: where version numbers (`LLVMVersion.cmake`) and the `HAVE_*` configure checks (`config-ix.cmake`) come from. Reference only; cmod does not read them |

The file list is the union of:

- every file CMake reads when it builds `llvm-min-tblgen` and `llvm-tblgen` on macOS arm64,
  taken from Ninja's dependency records;
- the extra BLAKE3 assembly files that Linux x86-64 builds;
- the inputs used by the reference checks below;
- whole library directories, where including all of a directory was cheap.

The import does not contain LLVM's own CMake build (`llvm/CMakeLists.txt` and the rest of
the tree it configures). To build with CMake, use upstream llvm-project.

## Building with cmod

The cmod manifests are added in later commits. The planned layout:

- **The repository root is the package a consumer depends on.** It is the
  `llvm-tblgen` binary, because a git dependency can only name a repository's root
  package.
- **The libraries are path sub-packages of it:**
  - Support
  - BLAKE3 assembly (Linux x86-64)
  - Demangle
  - TableGen
  - CodeGenTypes
  - TableGen Basic and Common
  - `llvm-min-tblgen`
- **CodeGenTypes runs `llvm-min-tblgen -gen-vt`** as a `[[generate]]` step to produce
  `llvm/CodeGen/GenVT.inc`. This is the only TableGen output that building
  `llvm-tblgen` needs.
- **`llvm/Config/config.h`, `llvm-config.h` and `abi-breaking.h`** are rendered from the
  upstream templates with `[configure]` and `[target.'cfg(...)'.configure]` values.
- **Platform differences** go in `[target.'cfg(...)'.build]` blocks.

Once the manifests are in place, a C++ package can use the tool as a host build
dependency:

```toml
[build-dependencies]
"github.com/<owner>/llvm-tblgen" = { tag = "<tag>" }
```

To build it directly, use LLVM Clang with its `clang-scan-deps`, or GCC 14. Apple clang
cannot build C++20 modules:

```sh
export CXX=/path/to/clang++ SCAN_DEPS=/path/to/clang-scan-deps
cmod build --release
```

Targets:

- macOS arm64.
- Linux x86-64 with Clang 17+ or GCC 14 (planned).
- Windows is out of scope for now.

## Checking the result

`llvm-tblgen` built from this repository should give byte-identical output to the
tool CMake builds from upstream llvm-project 19.1.7. Two of the checks, run from the
repository root:

```sh
llvm-tblgen -gen-vt -I llvm/include/llvm/CodeGen -I llvm/include \
  llvm/include/llvm/CodeGen/ValueTypes.td -o GenVT.inc
llvm-tblgen -gen-register-info -I llvm/lib/Target/AArch64 -I llvm/include \
  -I llvm/lib/Target llvm/lib/Target/AArch64/AArch64.td -o AArch64GenRegisterInfo.inc
```
