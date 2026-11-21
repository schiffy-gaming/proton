# proton-sge

`GE-Proton11-12` plus three small Wine bug fixes. The package fetches the exact
Wine tree GE built from, applies GE's own `wine-hotfixes` sequence in
`protonprep` order (their series change the wineserver protocol, so anything we
overlay must come from the same tree), applies the patches below, rebuilds only
the modules they touch as matched PE/Unix pairs (`ntdll`, `win32u`,
`winewayland.drv`), and overlays those files on the GE binary release. DXVK,
vkd3d-proton and everything else are GE's binaries. WineASIO is added for
Rocksmith.

## Using it

```nix
inputs.proton-sge = { url = "github:schiffy91/proton-sge"; inputs.nixpkgs.follows = "nixpkgs"; inputs.btrc.follows = "btrc"; };

# in a NixOS configuration
programs.steam.extraCompatPackages = [ inputs.proton-sge.packages.x86_64-linux.proton-sge ];
```

Steam then lists the tool as `proton-sge GE-Proton11-12 (Wayland)`; its name in Steam's configuration is
`proton-sge-GE-Proton11-12`. A host that has the 32-bit WineASIO files (`wineasio32.dll`,
`wineasio32.dll.so`) gives their directory with `proton-sge.override { extraFiles = ./assets; }`; without
it the tool carries 64-bit WineASIO only.

| Output | What |
|---|---|
| `packages.x86_64-linux.proton-sge` | the compatibility tool |
| `packages.x86_64-linux.tools` | `proton-sge-dev`, `-build`, `-install`, `-make`: the development loop below |
| `devShells.x86_64-linux.default` | the shell Wine is configured and built in |
| `checks.x86_64-linux.unit-tools`, `unit-pdb` | the tools' contract tests, and the build of the symbol fixture that `tests/pdb/README.md` says how to run |
| `checks.x86_64-linux.unit-ge-sequence` | GE's patch order as this package applies it, held against GE's own script |

Building the tool takes a Wine build, so it is not done on a hosted runner: `ci/local.json` names the job
`build`, and a pass recorded with [`ci-local`](https://github.com/schiffy91/ci-local) on the owner's
machine is where a commit shows it. The development commands are run from a checkout of this repository
(or with `PROTON_SGE_ROOT` naming one); `PROTON_SGE_EXTRA_FILES` names the WineASIO directory for a
development install.

GE's script cannot run here (it wants the `wine-staging` submodule and a git checkout), so the patches it
applies are written out in `ge-sequence.sh`, in its order. A rejected hunk in an overlaid module stops the
build; a patch missing from the list would not, and the result would be modules that do not match GE's
wineserver. `unit-ge-sequence` therefore runs the Wine section of GE's own script with its patch commands
only naming their patches, and fails unless the two lists are the same in the same order (866 patches at
GE-Proton11-12). What is left out on purpose is named in `tests/ge-sequence/compare.sh`: everything from
the absent `wine-staging` tree, and the OpenXR patch. After a rebase onto a new GE release, this check says
which lines of `ge-sequence.sh` to change.

## Patches

| Topic | Fixes |
|---|---|
| `wine-wayland-layered-windows` | Layered toplevels with constant alpha or a colour key uploaded a zero alpha byte and vanished (tooltips, splash screens). |
| `ntdll-delay-load` | `LdrResolveDelayLoadedAPI` wrote into a read-only `/guard:cf` delay-load IAT and crashed the module. |
| `win32u-load-driver-deadlock` | `load_desktop_driver()` waited forever on a stalled explorer desktop thread; the barrier is now bounded. |

Each patch is `git format-patch -s` output against the GE base and is meant to
go upstream to GE or Wine; the folder README explains symptom, root cause and
fix.

`patches/wine-wayland-focus` and `patches/ntdll-system-thread-signals` are
not applied. GE covers both since GE-Proton11-12: it posts `WM_CANCELMODE`
without blocking the event dispatcher, and its `em-fixups/0073` leaves the libc
thread pointer intact when a Unix-only system thread handles a signal. Their
patch files remain as references.

## DPI

Nothing here scales UIs. Like Windows, the DPI lives in the prefix registry
(`LogPixels`), written by the host's configuration (`wine-prefix-dpi` in schiffy91/nixos):
the Battle.net launcher sets it on its prefix before each start, and the Steam
default launch options run every game through `wine-prefix-dpi exec`, which
writes it into that game's prefix.

Battle.net follows the active KScreen output, including Sunshine's virtual
display. When that output's scale changes, the launcher restarts after any
running game closes, because Wine caches system DPI at process startup.
It waits for the previous prefix session to exit before changing the registry.

## Development

`make shell` enters the dev shell; `make setup` seeds `src/wine` from the
package's patched source and configures 64- and 32-bit build trees; `make
wayland`, `make win32u`, `make ntdll` rebuild one module and overlay it into a
dev copy of the compat tool that `make use` points Steam and the Battle.net
launcher at; `make restore` points them back at the store build. `make
wine-format-patch RANGE=...` exports commits from `src/wine` as patch files.
`make check-patches` and `make patch-lint` verify the series applies and is
well formed. `src/` is git-ignored scratch.

The dev shell supplies `proton-sge-dev`, `proton-sge-build`,
`proton-sge-install`, and `proton-sge-make` from `tools.nix`. Their BTRC
implementation lives in `tools/`; the same package is used by the Battle.net
test shell. `proton-sge-dev --help` lists launch, capture, and source commands.
