# Migrate to btrc's restructured standard library (Wave 10)

## What changed

The development tools (`tools/`) and their tests (`tests/tools/`) went through btrc's migration codemod (`python3 -m src.devex.migrate`), then were finished by hand. The Wine patches and the Nix package are untouched.

Codemod:

- Imports moved: `Library.CLI`, `Library.FileSystem`, `Library.Platform`, `Library.Process` and `Library.Console` now live under `Library.System.*`; `Library.Regex` and `Library.Strings` under `Library.Core.Text.*`. Imports of prelude modules (`Timer`, `JSON`, `Math`) are gone.
- `.len`, `.len()`, `.length()` and `.count()` are now the `.length` property.
- `a.equals(b)` is now `a == b`.

By hand, for APIs the new stdlib no longer offers to a program:

| Old call | Now |
| --- | --- |
| `ChildProcessExecutable.resolve(executable, cwd, environment, [])` | `ProtonEnvironment.resolve(executable, directory, environment)`, a new class in `tools/Runtime.btrc` |
| `ChildProcessEnvironment.assignmentHasName(entry, name)` | `ProtonEnvironment.names(entry, name)`, same file |
| `ChildProcess.descriptorCloseBound()` | `protonDescriptorCloseBound()`, a new function in `tools/native.h`, bound in `tools/btrc.toml` |
| `FileSystem.removeRecursivePath(path)` | `FileSystem.removeRecursive(path)` |
| `chunk.ok()` on a `FileReadResult`, `FILE_READ_DATA` | `chunk.isFailed()`, `FS_READ_DATA` |
| `int main(int argc, char** argv)` with `CLIArgs(argc, argv)` | `int main(Vector<string> given)` with `CLIArgs.from(given)` (the constructor is private now) |

The first three were internals of btrc's process provider that this tool used directly. btrc now keeps them in an unexported provider module, so the tool carries its own:

- `ProtonEnvironment.resolve` walks `PATH` as the child will see it and accepts a regular file with an execute bit. The stdlib version asked `access(X_OK)`, so it also accepted a directory of that name. That is the only behavior difference.
- `protonDescriptorCloseBound` returns the hard `RLIMIT_NOFILE`, or -1 when it is unbounded or above 1048576. It only matters when `close_range` is unavailable.

`tools/btrc.lock` and `tests/tools/btrc.lock` are regenerated because `tools/btrc.toml` gained a symbol. The old `tools/btrc.lock` still named the package `nixos_proton_custom_tools`.

## What was checked

With the Python reference compiler of the new btrc tree (btrc `a299d644c`, on macOS aarch64), and btrc's testkit linked at `tests/testkit`:

| Entry | Result |
| --- | --- |
| `tools/Main.btrc` | transpiles, no diagnostics |
| `tests/tools/ToolsTests.btrc` | transpiles, no diagnostics |
| `tests/tools/Integration.btrc` | transpiles, no diagnostics |
| `tests/tools/CommandFixture.btrc` | transpiles, no diagnostics |

`tools/native.h` passes `clang -std=c11 -Wall -Wextra -fsyntax-only` on macOS apart from unused-function warnings, which a header checked alone always gives.

For the Linux target the same compiler ran with `--target linux-aarch64` against a scratch sysroot: symlinks to the glibc, kernel-header and libX11 store paths this Mac already holds, with cflags-only pkg-config stand-ins. That type-checks and lowers the Linux providers of the stdlib and reads the real native headers. It compiles and links nothing. All four entries transpile for Linux with no diagnostics, so `native.h` (with the new `protonDescriptorCloseBound`) parses against glibc headers.

## What was not checked

- These tools only run on Linux (`/proc`, `close_range`, `setsid`). The C the transpiler emits was not compiled for Linux.
- No test was run. `unit-tools` runs the integration test that covers the launch path changed here: the `PATH` lookup, the failed exec and the closed descriptor.
- `Platform.programName()` now supplies `CLIArgs.program`. On Linux it reads `argv[0]` from `/proc/self/cmdline`, which is what `CommandFixture` needs to tell `umu-run` from the other names it is linked under. That was read in the stdlib source and not run.

## Remaining steps

1. Bump the `btrc` flake input to the revision that lands the restructured stdlib (`nix flake update btrc`) and commit `flake.lock`.
2. `nix flake check --no-build` (the `lint` job).
3. `ci/checks.sh unit` on x86_64 Linux: `unit-tools`, `unit-pdb`, `unit-ge-sequence`.
4. `nix build --no-link .#proton-sge .#tools` (the `build` job).
5. If the landed btrc's testkit manifest differs from `a299d644c`, rerun the compiler with `--fetch` in `tests/tools` to refresh `btrc.lock`.

## Merge order

This repository is a flake input of schiffy91/nixos. Merge this branch before the nixos migration bumps its `proton-sge` input, and after btrc itself lands.
