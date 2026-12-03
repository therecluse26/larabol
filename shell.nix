# Nix users: run `nix-shell` to get GnuCOBOL and make.
{ pkgs ? import <nixpkgs> { } }:

pkgs.mkShell {
  packages = [ pkgs.gnucobol pkgs.gnumake pkgs.gcc ];
}
