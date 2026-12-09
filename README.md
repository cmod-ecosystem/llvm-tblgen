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

The cmod manifests are added in later commits.

- **The repository root is the package a consumer depends on.** It is the
  `llvm-tblgen` binary, because a git dependency can only name a repository's root
  package (planned).
- **The libraries are path sub-packages of it**, one per LLVM library, each a
  `cmod.toml` in the library's own directory:

  | Package | Manifest | LLVM target | State |
  |---|---|---|---|
  | `llvm-headers` | `llvm/cmod.toml` | `llvm/include` and the configured `llvm/Config` headers | done |
  | `llvm-demangle` | `llvm/lib/Demangle/cmod.toml` | LLVMDemangle | done |
  | `llvm-support-blake3` | `llvm/lib/Support/BLAKE3/cmod.toml` | LLVMSupportBlake3, with the x86-64 assembly | done |
  | `llvm-support` | `llvm/lib/Support/cmod.toml` | LLVMSupport | done |
  | `llvm-tablegen` | `llvm/lib/TableGen/cmod.toml` | LLVMTableGen | done |
  | `llvm-tablegen-basic` | `llvm/utils/TableGen/Basic/cmod.toml` | LLVMTableGenBasic (a static library here, an object library in CMake) | done |
  | `llvm-min-tblgen` | `llvm/utils/TableGen/cmod.toml` | `llvm-min-tblgen`, a binary built from 7 of the files in its directory | done |
  | CodeGenTypes, TableGen Common | | | planned |

- **`llvm-headers` renders the configure-time headers** from the upstream templates
  in `llvm/include/llvm/Config`, with `[configure]` and
  `[target.'cfg(...)'.configure]` values: `llvm/Config/config.h`, `llvm-config.h`,
  `abi-breaking.h`, `Targets.def`, `AsmPrinters.def`, `AsmParsers.def`,
  `Disassemblers.def`, `TargetMCAs.def`, `TargetExegesis.def`, and
  `llvm/Support/VCSRevision.h`. The values are those of a CMake Release build with
  `LLVM_TARGETS_TO_BUILD=AArch64`. On macOS arm64 the headers are byte-identical to
  CMake's, except that the host and default triples have no Darwin version
  (`arm64-apple-darwin`). The Linux values (x86-64 and AArch64, glibc) come from
  `llvm/cmake/config-ix.cmake`. Windows is not configured.
- **The one glue file** is `llvm/cmod/VCSRevision.h.in`. LLVM writes `VCSRevision.h`
  with a CMake script, not from a template, so there is no upstream file to render.
- **Compile flags:** each library takes LLVM's flags that change the code
  (`-fno-exceptions`, `-fno-rtti`, `-funwind-tables`, `-fvisibility-inlines-hidden`,
  `-D__STDC_{CONSTANT,FORMAT,LIMIT}_MACROS`, and `-O3` in release). `NDEBUG` comes
  from cmod's release profile. A debug build has assertions and
  `LLVM_ENABLE_ABI_BREAKING_CHECKS`, as CMake's Debug build has. CMake's warning
  flags are not used.
- **CodeGenTypes will run `llvm-min-tblgen -gen-vt`** as a `[[generate]]` step to
  produce `llvm/CodeGen/GenVT.inc`. This is the only TableGen output that building
  `llvm-tblgen` needs.
- **Platform differences** go in `[target.'cfg(...)'.build]` blocks. For example, on
  macOS `llvm-support` adds `-include sys/resource.h`, which LLVM 19's
  `CrashRecoveryContext.cpp` needs with the macOS 27 SDK.

A package that links `llvm-support` must also list `llvm-headers`, `llvm-demangle`
and `llvm-support-blake3` as dependencies. cmod 0.1.0-alpha.10 links and includes
only a binary's direct path dependencies. `llvm-min-tblgen` therefore lists all six
library packages it needs. cmod also compiles a package once for each path spelling
it is reached by (`lib/Support` and `lib/TableGen/../Support` are two), so a clean
build of `llvm-min-tblgen` compiles LLVMSupport four times; the result is the same. It should also use `-fno-rtti` and
`-fno-exceptions`, as `llvm-config --cxxflags` would give it.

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

Each library package also builds on its own, for example
`cd llvm/lib/Support && cmod build --release`, and so does `llvm-min-tblgen`
(`cd llvm/utils/TableGen && cmod build --release`). `llvm-headers` has no sources, and
cmod 0.1.0-alpha.10 refuses to build it as the root package. It builds as a
dependency of any of the others.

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
