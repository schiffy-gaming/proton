# Migrate to btrc's restructured standard library (Wave 10)

## What changed

The development tools (`tools/`) and their tests (`tests/tools/`) went through btrc's migration codemod (`python3 -m src.devex.migrate`), then were finished by hand. The Wine patches and the Nix package are untouched.

Codemod:

- Imports moved: `Library.CLI`, `Library.FileSystem`, `Library.Platform`, `Library.Process` and `Library.Console` now live under `Library.System.*`; `Library.Regex` under `Library.Core.Text.*`. Imports of prelude modules (`Timer`, `JSON`, `Math`, and `Strings` since the improved codemod of btrc `8525f5920`) are gone.
- `.len`, `.len()`, `.length()` and `.count()` are now the `.length` property.
- `a.equals(b)` is now `a == b`.

By hand, for APIs whose shape or home changed:

| Old call | Now |
| --- | --- |
| `ChildProcessExecutable.resolve(executable, cwd, environment, [])`, `""` when not found | `ChildProcess.findExecutable(executable, cwd, environment)`, `null` when not found |
| `ChildProcessEnvironment.assignmentHasName(entry, name)` | `ChildProcess.assignmentHasName(entry, name)` |
| `ChildProcess.descriptorCloseBound()` | unchanged, see below |
| `FileSystem.removeRecursivePath(path)` | `FileSystem.removeRecursive(path)` |
| `chunk.ok()` on a `FileReadResult`, `FILE_READ_DATA` | `chunk.isFailed()`, `FS_READ_DATA` |
| `int main(int argc, char** argv)` with `CLIArgs(argc, argv)` | `int main(Vector<string> given)` with `CLIArgs.from(given)` (the constructor is private now) |

The first three were internals of btrc's process provider that this tool used directly. btrc `a299d644c` kept them in an unexported provider module, so the first pass of this branch carried its own copies (a `ProtonEnvironment` class in `tools/Runtime.btrc` and a `protonDescriptorCloseBound` function in `tools/native.h`). btrc's fix pass (`8525f5920`) made all three public on `ChildProcess` again, so those copies are gone, and `tools/native.h` and `tools/btrc.toml` are as on `main`.

One behavior differs from `main`. `ChildProcess.descriptorCloseBound()` now throws where the old call returned -1: when the hard `RLIMIT_NOFILE` cannot be read, is unlimited, or is above 1048576. The launcher then refuses to start Battle.net instead of relying on `close_range` alone. systemd's default hard limit (524288), which schiffy91/nixos does not change, is inside that range.

`tools/btrc.lock` is regenerated: the one on `main` still named the package `nixos_proton_custom_tools`. `tests/tools/btrc.lock` is unchanged.

## What was checked

With the Python reference compiler of the new btrc tree (btrc `8525f5920`: main plus the stdlib and codemod fix pass, on macOS aarch64), and btrc's testkit linked at `tests/testkit`. The first pass used `a299d644c` and had the same results:

| Entry | Result |
| --- | --- |
| `tools/Main.btrc` | transpiles, no diagnostics |
| `tests/tools/ToolsTests.btrc` | transpiles, no diagnostics |
| `tests/tools/Integration.btrc` | transpiles, no diagnostics |
| `tests/tools/CommandFixture.btrc` | transpiles, no diagnostics |

For the Linux target the same compiler ran with `--target linux-aarch64` against a scratch sysroot: symlinks to the glibc, kernel-header and libX11 store paths this Mac already holds, with cflags-only pkg-config stand-ins. That type-checks and lowers the Linux providers of the stdlib and reads the real native headers. It compiles and links nothing. All four entries transpile for Linux with no diagnostics, so `native.h` parses against glibc headers and the restored `ChildProcess` calls type-check against the Linux process provider.

## What was not checked

- These tools only run on Linux (`/proc`, `close_range`, `setsid`). The C the transpiler emits was not compiled for Linux.
- No test was run. `unit-tools` runs the integration test that covers the launch path changed here: the `PATH` lookup, the failed exec and the closed descriptor.
- The descriptor-limit refusal above was read in the stdlib source, not run.
- `Platform.programName()` now supplies `CLIArgs.program`. On Linux it reads `argv[0]` from `/proc/self/cmdline`, which is what `CommandFixture` needs to tell `umu-run` from the other names it is linked under. That was read in the stdlib source and not run.

## Remaining steps

1. Bump the `btrc` flake input to the revision that lands the restructured stdlib (`nix flake update btrc`) and commit `flake.lock`.
2. `nix flake check --no-build` (the `lint` job).
3. `ci/checks.sh unit` on x86_64 Linux: `unit-tools`, `unit-pdb`, `unit-ge-sequence`.
4. `nix build --no-link .#proton-sge .#tools` (the `build` job).
5. If the landed btrc's testkit manifest differs from `8525f5920`, rerun the compiler with `--fetch` in `tests/tools` to refresh `btrc.lock`.

## Merge order

This repository is a flake input of schiffy91/nixos. Merge this branch before the nixos migration bumps its `proton-sge` input, and after btrc itself lands.
