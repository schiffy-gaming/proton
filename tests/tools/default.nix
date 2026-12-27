{ pkgs, inputs }:
let
  src = pkgs.lib.fileset.toSource {
    root = ../..;
    fileset = pkgs.lib.fileset.intersection
      (pkgs.lib.fileset.unions [ ../../src ./. ])
      (pkgs.lib.fileset.fileFilter (
        file: file.hasExt "btrc" || file.hasExt "c" || file.hasExt "h" || file.name == "btrc.toml" || file.name == "btrc.lock"
      ) ../..);
  };
  programs = (inputs.btrc.lib.buildPackage pkgs) {
    name = "proton-tools-contract-tests";
    inherit src;
    packages = {
      proton-tools = "src";
      proton-tools-test = "tests/tools";
      proton-tools-integration = "tests/tools/integration";
      proton-command-fixture = "tests/tools/fixture";
    };
  };
in pkgs.runCommand "proton-tools-contract-check" {
  nativeBuildInputs = [ pkgs.rsync pkgs.coreutils pkgs.git pkgs.diffutils ];
} ''
  ${programs}/bin/proton-tools-test
  ${programs}/bin/proton-tools-integration ${programs}/bin/proton-tools ${programs}/bin/proton-command-fixture
  touch "$out"
''
