{pkgs ? import <nixpkgs> {}}:
pkgs.mkShell {
  nativeBuildInputs = with pkgs.buildPackages; [
    ruby_4_0
    gnumake
    gcc
  ];

  # Point gem builds at Bash; Nix has no /bin/sh.
  shellHook = ''
    export MAKEFLAGS="SHELL=${pkgs.bash}/bin/bash"
  '';
}
