{
  description = "proton: GE-Proton with a short series of Wine fixes, as a Steam compatibility tool";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    btrc = { url = "github:btr-apps/btrc"; inputs.nixpkgs.follows = "nixpkgs"; };
  };

  outputs = { self, nixpkgs, btrc }@inputs:
    let
      system = "x86_64-linux";  # the tool is GE-Proton's x86_64 build with rebuilt Wine modules laid over it
      pkgs = import nixpkgs { inherit system; config.allowUnfree = true; };
    in {
      packages.${system} = let
        proton = pkgs.callPackage ./nix/package.nix { inherit (pkgs) makeWrapper rsync unzip; };  # .override { extraFiles } adds 32-bit WineASIO
        tools = import ./nix/tools.nix { inherit pkgs btrc; };  # proton-dev, proton-build, proton-install
      in {
        inherit proton tools;
        default = proton;
      };

      devShells.${system}.default = import ./nix/dev-shell.nix {
        inherit pkgs btrc;
        tools = self.packages.${system}.tools;
        protonRoot = "";
      };

      checks.${system} = {  # the tool itself is built by .github/ci/local.json's job `build`
        unit-tools = import ./tests/tools { inherit pkgs inputs; };
        format = pkgs.runCommand "proton-format-check" {
          src = pkgs.lib.fileset.toSource {
            root = ./.;
            fileset = pkgs.lib.fileset.fileFilter (file: file.hasExt "btrc") ./.;
          };
        } ''
          export HOME="$TMPDIR"
          cd "$src"
          ${btrc.packages.${system}.btrc-format}/bin/btrc-format --check src/*.btrc tests/tools/*.btrc tests/tools/integration/*.btrc tests/tools/fixture/*.btrc
          touch "$out"
        '';
        unit-pdb = import ./tests/pdb { inherit pkgs; };
        unit-ge-sequence = import ./tests/ge-sequence { inherit pkgs; proton = self.packages.${system}.proton; };
      };
    };
}
