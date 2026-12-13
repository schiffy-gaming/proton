# proton

Steam compatibility tool: GE-Proton11-12 with a short series of Wine fixes, packaged with Nix.
`nix/package.nix` builds it from `resources/ge-sequence.sh` and `resources/patches/`; `src/` is the BTRC
dev CLI (`proton-dev`, `proton-build`, `proton-install`); `tests/` holds the flake checks.

## Build, run, test

- `btrc-build task package` builds the tool (`.#proton`) and the dev CLI (`.#tools`). Wine builds are slow:
  hosted CI never builds them, only `btrci` on the owner's machines.
- `btrc-build task lint` and `btrc-build task unit` run the flake checks; `btrc-build task testkit` links
  btrc's testkit for a local `btrc-build`.
- Dev loop: `btrc-build task setup`, then `btrc-build task wayland` (or `ntdll`, `win32u`); scratch trees
  live in the git-ignored `build/`.

## Rules

- `x86_64-linux` only.
- GE-Proton, Wine, WineASIO and Valve names refer to upstream; keep them.
- Patches stay `git format-patch -s` output with a topic README, and must not name local projects.
- After a GE rebase, `resources/ge-sequence.sh` must match GE's own order (`unit-ge-sequence`).
- Commits are signed through 1Password (op-ssh-sign). Never bypass signing.
