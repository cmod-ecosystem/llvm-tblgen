# llvm-tblgen for cmod

This repository packages LLVM's `llvm-tblgen` code generator so it can be built with
[cmod](https://github.com/satishbabariya/cmod), and with it `llvm-dis`, `FileCheck`,
`llvm-as`, `verify-uselistorder` and `opt`. It contains only the part of LLVM 19.1.7 those
tools need, and the upstream tests that check them. cmod clones a git dependency whole:
for this repository that is about 21 MB to download and a 104 MB checkout of 6,700 files
(18 MB of them tests), instead of the whole llvm-project history.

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

The first import has 850 files; a second (911 files) adds what `llvm-dis` and
`FileCheck` need, a third (1,898 files) what `llvm-as` and
`verify-uselistorder` need, and a fourth (2,935 files) what `opt` needs. They are
listed after this table.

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

The second import adds:

| Path | Files | What |
|---|---|---|
| `llvm/lib/{TargetParser,BinaryFormat,Bitstream/Reader,Remarks,IR,Bitcode/Reader,FileCheck}` | 138 | LLVMTargetParser, LLVMBinaryFormat, LLVMBitstreamReader, LLVMRemarks, LLVMCore, LLVMBitReader, LLVMFileCheck |
| `llvm/tools/llvm-dis`, `llvm/utils/FileCheck` | 4 | The two tools |
| `llvm/include/llvm`, `llvm/include/llvm-c` | 209 | Headers their compiles read |
| `llvm/lib/Target/{ARM,RISCV}/*.td` | 85 | Inputs of TargetParser's ARM, AArch64 and RISC-V tables |
| `llvm/test/Bitcode` | 484 | Upstream's tests and `.bc` inputs, used to check the tools |

The third import adds:

| Path | Files | What |
|---|---|---|
| `llvm/lib/{AsmParser,Bitcode/Writer,IRReader,Analysis,Object,MC,MC/MCParser,TextAPI,ProfileData}` | 285 | LLVMAsmParser, LLVMBitWriter, LLVMIRReader, LLVMAnalysis, LLVMObject, LLVMMC, LLVMMCParser, LLVMTextAPI, LLVMProfileData |
| `llvm/lib/DebugInfo/{DWARF,PDB,CodeView,MSF,BTF,Symbolize}` | 165 | The DebugInfo libraries ProfileData uses through Symbolize (PDB without `DIA/`) |
| `llvm/tools/llvm-as`, `llvm/tools/verify-uselistorder` | 4 | The two tools |
| `llvm/include/llvm`, `llvm/include/llvm-c` | 519 | Headers their compiles read |
| `llvm/test/{Assembler,Verifier,Feature}` | 925 | Upstream's tests, used to check the tools |

The fourth import adds:

| Path | Files | What |
|---|---|---|
| `llvm/lib/{CodeGen,Target,Transforms,Passes,Linker,IRPrinter,Extensions,Frontend}` | 684 | LLVMCodeGen (with LiveDebugValues), LLVMAsmPrinter, LLVMGlobalISel, LLVMSelectionDAG, LLVMTarget, the eleven Transforms libraries, LLVMPasses, LLVMLinker, LLVMIRPrinter, LLVMExtensions, LLVMFrontendOpenMP, LLVMFrontendOffloading |
| `llvm/lib/Target/AArch64/{.,GISel,AsmParser,MCTargetDesc,TargetInfo,Utils}` | 111 | The AArch64 backend `opt` links (its `.td` files were in the first import) |
| `llvm/tools/opt` | 5 | The tool, with LLVMOptDriver |
| `llvm/include/llvm`, `llvm/include/llvm-c` | 521 | Headers their compiles read, and `.td` files table generation reads |
| `llvm/test/Transforms/*` | 1,614 | The top-level tests of twelve directories, used to check the tool |

The file list is the union of:

- every file CMake reads when it builds `llvm-min-tblgen` and `llvm-tblgen` on macOS arm64,
  and `llvm-as` and `opt` on Linux, taken from Ninja's dependency records;
- the extra BLAKE3 assembly files that Linux x86-64 builds;
- the inputs used by the reference checks below;
- whole library directories, where including all of a directory was cheap.

The import does not contain LLVM's own CMake build (`llvm/CMakeLists.txt` and the rest of
the tree it configures). To build with CMake, use upstream llvm-project.

## Building with cmod

- **The repository root is the package a consumer depends on.** It is the
  `llvm-tblgen` binary (`cmod.toml`, CMake's 44 files), because a git dependency
  can only name a repository's root package.
- **The libraries are path sub-packages of it**, one per LLVM library or
  generator target, each a `cmod.toml` in the directory of the CMake file that
  defines it:

  | Package | Manifest | LLVM target | State |
  |---|---|---|---|
  | `llvm-headers` | `llvm/cmod.toml` | `llvm/include` and the configured `llvm/Config` headers | done |
  | `llvm-demangle` | `llvm/lib/Demangle/cmod.toml` | LLVMDemangle | done |
  | `llvm-support-blake3` | `llvm/lib/Support/BLAKE3/cmod.toml` | LLVMSupportBlake3, with the x86-64 assembly | done |
  | `llvm-support` | `llvm/lib/Support/cmod.toml` | LLVMSupport | done |
  | `llvm-tablegen` | `llvm/lib/TableGen/cmod.toml` | LLVMTableGen | done |
  | `llvm-tablegen-basic` | `llvm/utils/TableGen/Basic/cmod.toml` | LLVMTableGenBasic (a static library here, an object library in CMake) | done |
  | `llvm-min-tblgen` | `llvm/utils/TableGen/cmod.toml` | `llvm-min-tblgen`, a binary built from 7 of the files in its directory | done |
  | `llvm-codegentypes` | `llvm/lib/CodeGenTypes/cmod.toml` | LLVMCodeGenTypes, and `vt_gen` (`GenVT.inc`) | done |
  | `llvm-tablegen-common` | `llvm/utils/TableGen/Common/cmod.toml` | LLVMTableGenCommon (a static library here, an object library in CMake) | done |
  | `llvm-intrinsics-gen` | `llvm/include/llvm/IR/cmod.toml` | `intrinsics_gen`: the IR headers, no sources | done |

- **`llvm-headers` renders the configure-time headers** from the upstream templates
  in `llvm/include/llvm/Config`, with `[configure]` and
  `[target.'cfg(...)'.configure]` values: `llvm/Config/config.h`, `llvm-config.h`,
  `abi-breaking.h`, `Targets.def`, `AsmPrinters.def`, `AsmParsers.def`,
  `Disassemblers.def`, `TargetMCAs.def`, `TargetExegesis.def`, and
  `llvm/Support/VCSRevision.h`. The values are those of a CMake Release build with
  `LLVM_TARGETS_TO_BUILD=AArch64`. On macOS arm64 the headers are byte-identical to
  CMake's, except that the host and default triples have no Darwin version
  (`arm64-apple-darwin`). The Linux values (x86-64 and AArch64, glibc) come from
  `llvm/cmake/config-ix.cmake`. The Windows values (x86-64, MSVC) are those of
  CMake's MSVC build of upstream, which `.github/workflows/cmake-reference.yml`
  runs; the headers cmod renders with them have the same text as CMake's, whose
  lines end in CRLF.
- **The one glue file** is `llvm/cmod/VCSRevision.h.in`. LLVM writes `VCSRevision.h`
  with a CMake script, not from a template, so there is no upstream file to render.
- **Compile flags:** each library takes LLVM's flags that change the code
  (`-fno-exceptions`, `-fno-rtti`, `-funwind-tables`, `-fvisibility-inlines-hidden`,
  `-D__STDC_{CONSTANT,FORMAT,LIMIT}_MACROS`, and `-O3` in release). With MSVC they
  are the options CMake's MSVC build passes instead (`/EHs-c-`, `/GR-`,
  `/Zc:__cplusplus`, `/permissive-`, the `_CRT_*` and `UNICODE` defines and so
  on), in `[target.'cfg(compiler = "msvc")'.build]` blocks. `NDEBUG` comes
  from cmod's release profile. A debug build has assertions and
  `LLVM_ENABLE_ABI_BREAKING_CHECKS`, as CMake's Debug build has. CMake's warning
  flags are not used.
- **TableGen outputs are `[[generate]]` tool steps** (ADR 0006) that run
  `llvm-min-tblgen`, a `[build-dependencies]` entry built for the host in release,
  with CMake's arguments and a depfile. Of the 22 runs `ninja llvm-tblgen` makes,
  `llvm-codegentypes` makes one (`-gen-vt`, `llvm/CodeGen/GenVT.inc`, the only
  output `llvm-tblgen`'s sources include), and `llvm-intrinsics-gen` the other 21
  (`Attributes.inc`, `IntrinsicImpl.inc`, `IntrinsicEnums.inc` and the 18
  `Intrinsics<Target>.h`). The root depends on `llvm-intrinsics-gen` only because
  CMake's `llvm-tblgen` depends on `intrinsics_gen`. The steps leave out CMake's
  `--write-if-changed` (cmod installs an output only when it changed) and its
  `-I build/include` (no `.td` file includes a generated file). Their outputs are
  byte-identical to CMake's. They run on the user's machine: a consumer of this
  repository as a git dependency must list it in `[security] build_tools`.
- **Platform differences** go in `[target.'cfg(...)'.build]` blocks. For example, on
  macOS `llvm-support` adds `-include sys/resource.h`, which LLVM 19's
  `CrashRecoveryContext.cpp` needs with the macOS 27 SDK, and on Windows it names
  the system libraries LLVMSupport links (`psapi`, `ntdll` and five more), which
  cmod links into every program that uses it (ADR 0007).

`llvm-min-tblgen` lists all six library packages it needs and the root all nine,
although cmod 0.1.0-alpha.11 and later link and include a path dependency's own
path dependencies: 0.1.0-alpha.10 linked only a binary's direct ones. A C++
package that links these libraries should also use `-fno-rtti` and
`-fno-exceptions`, as `llvm-config --cxxflags` would give it.

Use cmod 0.1.0-alpha.12 or later: `llvm-support` names its Windows libraries in
a `[target.*.build]` block, which earlier versions reject on every platform.
cmod builds each package once per build: a clean
build of the root compiles 416 units (LLVMSupport and the other libraries once for
the target and once for the host tool), and a second build compiles and links
nothing. 0.1.0-alpha.10 builds correctly too, but compiles a package once for each
path spelling it is reached by, about 2,400 units, and relinks on every build.

A C++ package can use the tool as a host build dependency. A fetched tool runs
only with your consent, so list the repository in `[security] build_tools` too:

```toml
[build-dependencies]
llvm-tblgen = { git = "https://github.com/cmod-ecosystem/llvm-tblgen", branch = "cmod-support" }

[[generate]]
tool = "llvm-tblgen"
args = ["-gen-intrinsic-enums", "-I", "{dep:llvm-tblgen}/llvm/include/llvm/IR",
        "-I", "{dep:llvm-tblgen}/llvm/include", "{input}", "-o", "{output}", "-d", "{depfile}"]
inputs = ["{dep:llvm-tblgen}/llvm/include/llvm/IR/Intrinsics.td"]
outputs = ["my_app/IntrinsicEnums.inc"]
depfile = true

[security]
build_tools = ["https://github.com/cmod-ecosystem/llvm-tblgen"]
```

The cmod manifests are on the `cmod-support` branch. `main` holds only the
unmodified upstream import and this README.

To build it directly, use LLVM Clang with its `clang-scan-deps`. Apple clang
cannot build C++20 modules:

```sh
export CXX=/path/to/clang++ SCAN_DEPS=/path/to/clang-scan-deps
cmod build --release
```

To build with GCC 14, add `compiler = "gcc"` to `[toolchain]` in the root
`cmod.toml` (the libraries build with the root's compiler) and set `CXX=g++-14`.

To build with MSVC, add `compiler = "msvc"` there instead and run cmod from a
Developer PowerShell or Developer Command Prompt for Visual Studio, where `cl`,
`link` and `ml64` are on `PATH`:

```powershell
cmod build --release
.\build\release\llvm-tblgen.exe --version
```

Use cmod 0.1.0-alpha.14 or later on Windows. Earlier versions build this
repository, but have two Windows gaps:
- 0.1.0-alpha.13 named object files after their sources' whole paths. A project
  that uses llvm-tblgen as a git dependency from a directory as deep as
  `C:\Users\<name>\source\repos\<project>` failed with `cl` error C1083, past
  Windows' 260-character path limit.
- 0.1.0-alpha.12 also wrote the program without the `.exe` extension
  (`build\release\llvm-tblgen`), which only Git Bash runs.

Each library package also builds on its own, for example
`cd llvm/lib/Support && cmod build --release`, and so does `llvm-min-tblgen`
(`cd llvm/utils/TableGen && cmod build --release`). `llvm-headers` and
`llvm-intrinsics-gen` have no sources: with cmod 0.1.0-alpha.11 or later they
build on their own too, generating their headers.

Targets:

- macOS arm64 with LLVM Clang.
- Linux x86-64 with Clang 18 or GCC 14.
- Windows x86-64 with MSVC (CI uses Visual Studio 18, MSVC 14.52).

CI (`.github/workflows/check.yml`) builds each of these with the released cmod,
runs `cmod/check.sh`, and checks that a second build does nothing. It then runs
`cmod/consumer.sh`: a new project uses `llvm-tblgen` as a host build dependency,
as above but by path, generates `IntrinsicEnums.inc` with it, and prints values
from it; a second build of that project does nothing either.

## llvm-dis and FileCheck

Each tool is a package of its own, built from its directory. Its libraries are
packages under `llvm/lib`, and TargetParser generates its ARM, AArch64 and
RISC-V tables with `llvm-min-tblgen`, built from this repository for the host:

```sh
(cd llvm/tools/llvm-dis && cmod build --release)
(cd llvm/utils/FileCheck && cmod build --release)
```

`cmod/dis-check.sh` compares `llvm-dis`'s output for every `.bc` file in
`llvm/test/Bitcode`, and the three generated tables, with those of the tools
CMake builds from upstream 19.1.7 (`cmod/DIS-SHA256SUMS`); the 74 inputs
upstream's tool rejects must be rejected too (`cmod/DIS-FAILS`). One input,
`Inputs/PR23310.bc`, is not compared: upstream's own `llvm-dis` prints it
differently from run to run.

```sh
cmod/dis-check.sh llvm/tools/llvm-dis/build/release/llvm-dis \
    llvm/lib/TargetParser/build/release/gen/include
```

`cmod/upstream-tests.py` runs the tests of an `llvm/test` directory whose `RUN:`
lines use only the tools in the directories it is given, `not`, `count` and
`grep`, as lit would. With `llvm-dis` and `FileCheck`, 67 of `llvm/test/Bitcode`'s
tests run; the others need tools outside this repository:

```sh
python3 cmod/upstream-tests.py llvm/test/Bitcode \
    llvm/tools/llvm-dis/build/release llvm/utils/FileCheck/build/release
```

## llvm-as and verify-uselistorder

Two more tools, built the same way. Their libraries are AsmParser, BitWriter,
IRReader, Analysis, Object, MC, MCParser, TextAPI, ProfileData, and the
DebugInfo libraries (DWARF, PDB, CodeView, MSF, BTF and Symbolize) that
ProfileData uses:

```sh
(cd llvm/tools/llvm-as && cmod build --release)
(cd llvm/tools/verify-uselistorder && cmod build --release)
```

On Windows, CMake finds the DIA SDK Visual Studio installs and builds
DebugInfo/PDB with it; this repository turns it off (`LLVM_ENABLE_DIA_SDK`, as
`-DLLVM_ENABLE_DIA_SDK=OFF` would), so PDB files are read with LLVM's native
reader, as on every other platform.

`cmod/as-check.sh` runs `llvm-as` on every `.ll` file in `llvm/test/Assembler`,
`Bitcode`, `Verifier` and `Feature`. The bitcode it writes must be byte for
byte what CMake's `llvm-as` 19.1.7 writes, and `llvm-dis` must print it as
CMake's `llvm-dis` prints that tool's bitcode (`cmod/AS-SHA256SUMS`, 1,236
outputs). The 567 inputs upstream's tool rejects, the invalid IR the Verifier
and Assembler tests feed it, must be rejected too (`cmod/AS-FAILS`):

```sh
cmod/as-check.sh llvm/tools/llvm-as/build/release/llvm-as \
    llvm/tools/llvm-dis/build/release/llvm-dis
```

With all four tools, 855 of upstream's tests in those directories run and
pass: 442 in Assembler, 173 in Bitcode, 227 in Verifier and 13 in Feature.

```sh
for t in Assembler Bitcode Verifier Feature; do
  python3 cmod/upstream-tests.py llvm/test/$t \
      llvm/tools/llvm-as/build/release llvm/tools/llvm-dis/build/release \
      llvm/tools/verify-uselistorder/build/release llvm/utils/FileCheck/build/release
done
```

## opt

`opt` links CodeGen, Target, the Transforms libraries, Passes and the AArch64
backend, AArch64 being the only target this repository configures
(`llvm/cmod.toml`). The backend's 20 tables (`AArch64Gen*.inc`) come from
`llvm/lib/Target/AArch64/CommonTableGen`, packages with no sources that run
this repository's own `llvm-tblgen`, built for the host, on `AArch64.td`, as
CMake's `AArch64CommonTableGen` does. Four of the tables hold string tables,
which CMake has `llvm-tblgen` write as arrays of characters when the compiler
is MSVC (`--long-string-literals=0`). Their steps are in two
`[[target.'cfg(...)'.generate]]` blocks, one for MSVC and one for every other
compiler, so they need cmod 0.1.0-alpha.18 or later: an older cmod ignores the
blocks, and the first compile that includes one of the four tables fails.
`OMP.h.inc` and
`OMP.inc` come from `llvm/include/llvm/Frontend/OpenMP`, with `llvm-min-tblgen`:

```sh
(cd llvm/tools/opt && cmod build --release)
```

`cmod/opt-check.sh` runs `opt -O2 -S` on every `.ll` file at the top of the
twelve `llvm/test/Transforms` directories and compares the output, the 20
AArch64 tables and the two OpenMP ones with those of CMake's `opt` 19.1.7,
configured the same way (`cmod/OPT-SHA256SUMS`, 1,630 outputs). The two
inputs on which upstream's `opt -O2` crashes must fail here too
(`cmod/OPT-FAILS`). The reference on each platform is CMake's build on that
platform, recorded by `.github/workflows/cmake-reference.yml`:

- Linux x86-64 and arm64 give the same sums.
- On macOS one output differs: `opt` folds calls to math functions with the
  host's own math library, and Apple's `tan` differs from glibc's in the last
  bit of one constant (`cmod/OPT-SHA256SUMS.macos`).
- On Windows with MSVC the four string-table files differ
  (`cmod/OPT-SHA256SUMS.windows`); `opt`'s output does not.

```sh
g=llvm/lib/Target/AArch64/CommonTableGen
cmod/opt-check.sh llvm/tools/opt/build/release/opt \
    llvm/include/llvm/Frontend/OpenMP/build/release/gen/include \
    $g/build/release/gen/include
```

With `opt` too, 2,573 of upstream's tests run and pass: 998 in Assembler,
Bitcode, Verifier and Feature, and 1,575 in the Transforms directories.

## Checking the result

`llvm-tblgen` built from this repository gives byte-identical output to the tool
CMake builds from upstream llvm-project 19.1.7. `cmod/check.sh` runs seven
generators (intrinsics, value types, attributes, and the AArch64 register and
subtarget tables) and compares the 14 outputs and depfiles with the SHA-256 sums
of CMake's tool's output in `cmod/SHA256SUMS`:

```sh
cmod build --release
cmod/check.sh build/release/llvm-tblgen
```

The seven generated files are the same on every platform. Five depfiles differ on
Windows, where LLVM joins an include directory and the file found in it with a
backslash (`llvm/include\llvm/IR/Intrinsics.td`). `cmod/SHA256SUMS.windows` holds
the sums of CMake's MSVC build of upstream, and `check.sh` uses them on Windows.
