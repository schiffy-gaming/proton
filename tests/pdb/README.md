# CSP symbol enumeration regression

This fixture exercises Wine's Windows `dbghelp` API with a generated PDB:
two functions folded to the same address, a public symbol without CodeView
records, wildcard filtering, and callback cancellation. The tiny C inputs
produce the Windows ABI/debug records under test; the application and launcher
tests are BTRC, in schiffy91/nixos (`tests/gaming/GamingTests.btrc`).

Run from this repository in a desktop session (uses an isolated temporary prefix):

```sh
fixture=$(nix build --no-link --print-out-paths .#checks.x86_64-linux.unit-pdb)
proton=$(nix build --no-link --print-out-paths .#proton-sge)
test_prefix=$(mktemp -d "${XDG_CACHE_HOME:-$HOME/.cache}/ac-pdb-test.XXXXXX")
mkdir -p "$test_prefix/pfx"
cd /tmp
WINEPREFIX="$test_prefix/pfx" WINEARCH=win64 WINEDEBUG=-all \
  WINE_DBGHELP_OLD_PDB=1 steam-run "$proton/files/bin/wine" \
  "$fixture/PdbSymbols.exe" "Z:$fixture/Folded.dll"
```

Expected: `PASS` and exit 0. (`test_prefix` lives under `$HOME` rather than
`/tmp` because `steam-run` mounts a private `/tmp` inside its FHS sandbox.)

Recorded evidence on **GE-Proton11-12** (`x86_64-linux`, `FRACTAL-NORTH`):

- With `WINE_DBGHELP_OLD_PDB=1`: `PASS` and exit 0 (`first=180001000
  second=180001000 public=180001010 calls=5`, `cancellation: callbacks=1`).
- Without `WINE_DBGHELP_OLD_PDB`: still reproduces the missing folded alias and
  public symbol (`first=180001000 second=0 public=0 calls=2`) and exits 5.

`WINE_DBGHELP_OLD_PDB=1` is therefore still required on GE-Proton11-12, and the
Assetto Corsa wrapper in `schiffy91/nixos` must keep setting it. (Earlier
evidence on **GE-Proton11-7** matched these results and also confirmed live CSP
0.2.11 initialization.) Do not replace the shared tool with an older release
merely to recover its previous PDB reader.
