# proton

[github.com/schiffy-gaming/proton](https://github.com/schiffy-gaming/proton)

A Nix-packaged Steam compatibility tool layering three targeted Wine bug fixes and WineASIO onto `GE-Proton11-12` without rebuilding DXVK or vkd3d-proton.

`nix/package.nix` fetches the exact Valve Wine commit used by `GE-Proton11-12` (`fda79a5859`), applies GE's 866 `wine-hotfixes` patches in `protonprep` order (`resources/ge-sequence.sh`), applies the active patches below, rebuilds only `ntdll`, `win32u`, and `winewayland.drv` as matched PE/Unix pairs, and overlays them onto GE's binary release tarball.

## Active patches

| Topic | Fix |
| --- | --- |
| `wine-wayland-layered-windows` | Fixes zero-alpha uploads on layered Wayland toplevels with constant alpha or a color key (tooltips, splash screens). |
| `ntdll-delay-load` | Makes read-only `/guard:cf` delay-load IAT pages writable before `LdrResolveDelayLoadedAPI` patches them. |
| `win32u-load-driver-deadlock` | Bounds `load_desktop_driver()` so a stalled explorer desktop thread cannot block startup indefinitely. |

Each topic under `resources/patches/` is `git format-patch -s` output with a topic README explaining symptom, root cause, and fix. `wine-wayland-focus` and `ntdll-system-thread-signals` remain unapplied as references because `GE-Proton11-12` covers both upstream.

## Usage on NixOS

```nix
inputs.proton = {
  url = "github:schiffy-gaming/proton";
  inputs.nixpkgs.follows = "nixpkgs";
  inputs.btrc.follows = "btrc";
};

# In your NixOS configuration:
programs.steam.extraCompatPackages = [ inputs.proton.packages.x86_64-linux.proton ];
```

Steam lists the tool as `proton GE-Proton11-12 (Wayland)` (config name `proton-GE-Proton11-12`). It ships 64-bit WineASIO for Rocksmith by default; pass `proton.override { extraFiles = ./wineasio; }` (or `PROTON_EXTRA_FILES` for dev installs) to include `wineasio32.dll` and `wineasio32.dll.so`.

Platform note: `x86_64-linux` only. UI DPI is not managed here; set `LogPixels` in the Wine prefix before launch.

## Flake outputs and checks

| Output | Purpose |
| --- | --- |
| `packages.x86_64-linux.proton` | Steam compatibility tool (`default`) |
| `packages.x86_64-linux.tools` | BTRC dev CLI from `src/` (`proton-dev`, `proton-build`, `proton-install`) |
| `devShells.x86_64-linux.default` | Nix shell for configuring and building Wine |
| `checks.x86_64-linux.unit-tools` | Contract tests for the BTRC tools |
| `checks.x86_64-linux.unit-pdb` | Symbol fixture build (see `tests/pdb/README.md`) |
| `checks.x86_64-linux.unit-ge-sequence` | Verifies `resources/ge-sequence.sh` matches GE's own patch order (866 patches) |

`unit-ge-sequence` runs the Wine section of GE's own script as a dry run and fails on any missing or reordered patch after a rebase (intentionally excluding `wine-staging` and the OpenXR patch, listed in `tests/ge-sequence/compare.sh`). Full compat-tool builds run on the owner's machines through `btrci` (the `build` job in `.github/ci/local.json`) because hosted CI runners do not build Wine.

## Development

```sh
btrc-build task lint            # nix flake check --no-build
btrc-build task unit            # flake checks named unit-*
btrc-build task package         # build the compat tool and the dev tools
btrc-build task shell           # enter the Wine Nix dev shell
btrc-build task setup           # dev compat tool, seed build/wine, configure 64- and 32-bit trees
btrc-build task wayland         # rebuild and overlay winewayland.drv (also: ntdll, win32u)
btrc-build task restore         # point Steam back at the packaged tool
btrc-build task check-patches   # verify patches apply and pass hygiene checks
```

`build/` is git-ignored scratch for the Wine source and build trees. Run `proton-dev --help` inside the dev shell for launch, capture, and source commands.
