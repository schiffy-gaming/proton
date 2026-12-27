{ pkgs ? import (builtins.getFlake "git+file://${toString ./..}").inputs.nixpkgs {
    system = "x86_64-linux";
    config.allowUnfree = true;
  }
, btrc ? builtins.getFlake (builtins.flakeRefToString (builtins.removeAttrs (builtins.fromJSON (builtins.readFile ../flake.lock)).nodes.btrc.locked [
    "narHash" "lastModified" "lastModifiedDate" "revCount" "dirtyRev" "dirtyShortRev"
  ]))
, tools ? import ./tools.nix { inherit pkgs btrc; }
, target ? "64"
, protonRoot ? toString ./..
}:

let
  btrcPackages = btrc.packages.${pkgs.stdenv.hostPlatform.system};
  shellHook = ''
    export PROTON_IN_DEV_SHELL=1
    ${if protonRoot != "" then ''export PROTON_ROOT="${protonRoot}"'' else ''export PROTON_ROOT="''${PROTON_ROOT:-$PWD}"''}
    export PROTON_DEV_ROOT="$PROTON_ROOT/build"
    export PROTON_WINE_SRC="$PROTON_DEV_ROOT/wine"
    export PROTON_WINE64_BUILD="$PROTON_DEV_ROOT/wine64"
    export PROTON_WINE32_BUILD="$PROTON_DEV_ROOT/wine32"
    export PROTON_JOBS="''${PROTON_JOBS:-$(nproc)}"
    mkdir -p "$PROTON_DEV_ROOT"

    if [ "''${PROTON_QUIET_SHELL:-}" = 1 ]; then
      return
    fi

    cat <<EOF
proton dev shell
  sources: $PROTON_DEV_ROOT
  loop:    proton-dev setup | proton-build wayland | proton-build win32u | proton-build ntdll
EOF
  '';

  commonPackages = with pkgs; [
    tools
    btrcPackages.btrc-build-shell
    btrcPackages.btrc-format-shell
    btrcPackages.btrcpy
    btrcPackages.btrc-native-plan
    autoconf
    automake
    bison
    dotool
    flex
    glslang
    git
    gnumake
    imagemagick
    kdotool
    meson
    ninja
    perl
    pkg-config
    python3
    umu-launcher
    wayland-scanner
    pkgsCross.mingw-msvcrt-x86_64.buildPackages.gcc
    pkgsCross.mingw-msvcrt-i686.buildPackages.gcc
  ];

  buildInputs64 = with pkgs; [
      dbus
      fontconfig
      freetype
      libGL
      libxkbcommon
      mesa
      vulkan-headers
      vulkan-loader
      wayland
      libx11
  ];

  buildInputs32 = with pkgs.pkgsi686Linux; [
      dbus
      fontconfig
      freetype
      libGL
      libxkbcommon
      mesa
      vulkan-loader
      wayland
      libx11
  ];
in
if target == "32" then
  pkgs.pkgsi686Linux.mkShell {
    packages = commonPackages;
    buildInputs = buildInputs32;
    # btrc-build debug builds compile strict C at -O0 with -Werror; nixpkgs'
    # fortify wrapper rejects -O0 with _FORTIFY_SOURCE. Release derivations keep hardening.
    hardeningDisable = [ "fortify" "fortify3" ];
    inherit shellHook;
  }
else
  pkgs.mkShell {
    packages = commonPackages;
    buildInputs = buildInputs64;
    hardeningDisable = [ "fortify" "fortify3" ];
    inherit shellHook;
  }
