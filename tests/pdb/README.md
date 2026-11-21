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
test_prefix=$(mktemp -d /tmp/ac-pdb-test.XXXXXX)
cd /tmp
WINEPREFIX="$test_prefix/pfx" WINEARCH=win64 WINEDEBUG=-all \
  WINE_DBGHELP_OLD_PDB=1 steam-run "$proton/files/bin/wine" \
  "$fixture/PdbSymbols.exe" "Z:$fixture/Folded.dll"
```

Expected: `PASS` and exit 0.

The recorded evidence is from **GE-Proton11-7**: omitting
`WINE_DBGHELP_OLD_PDB` reproduced missing symbols and exit 5, the compatible
reader passed, and live CSP 0.2.11 initialization worked on the same Proton.

The fixture has not been rerun on a later release; that is in the repository's
[issues](https://github.com/schiffy91/proton-sge/issues). Do not replace the
shared tool with an older release merely to recover its previous PDB reader.
