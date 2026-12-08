{ pkgs, inputs }:
let
  selkies = pkgs.callPackage ./selkies.nix { };
in
{
  inherit selkies;
  default = selkies;
  interposers = pkgs.runCommand "selkies-interposers-${selkies.version}" { } ''
    mkdir -p "$out/lib"
    ln -s ${selkies}/lib/selkies/preload/* "$out/lib/"
  '';
  stream = pkgs.callPackage ./stream.nix { inherit selkies; };
  stream-app = pkgs.callPackage ./stream-app.nix {
    inherit selkies;
    nixpkgsSource = inputs.nixpkgs;
  };
}
