{
  description = "pi – AI coding agent";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    { self, nixpkgs, ... }:
    let
      systems = [
        "aarch64-linux"
        "x86_64-linux"
        "aarch64-darwin"
        "x86_64-darwin"
      ];
      forEachSystem = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      hashes = builtins.fromJSON (builtins.readFile ./nix/hashes.json);
    in
    {
      packages = forEachSystem (
        pkgs:
        let
          node_modules = pkgs.callPackage ./nix/node_modules.nix {
            hash = hashes.${pkgs.system} or "";
          };
          pi = pkgs.callPackage ./nix/pi.nix {
            inherit node_modules;
          };
        in
        {
          default = pi;
          inherit pi node_modules;

          # Helper: build with fakeHash to discover the real FOD hash.
          # Run: nix build .#node_modules_updater
          # The error message will contain the correct hash for nix/hashes.json.
          node_modules_updater = node_modules.override {
            hash = pkgs.lib.fakeHash;
          };
        }
      );

      checks = forEachSystem (
        pkgs:
        let
          node_modules = pkgs.callPackage ./nix/node_modules.nix {
            hash = hashes.${pkgs.system} or "";
          };
        in
        {
          tests = pkgs.callPackage ./nix/tests.nix {
            inherit node_modules;
          };
        }
      );

      devShells = forEachSystem (pkgs: {
        default = pkgs.mkShell {
          packages = with pkgs; [
            bun
            nodejs
            ripgrep
            fd
            pkg-config
          ];
        };
      });

      overlays.default =
        final: _prev:
        let
          node_modules = final.callPackage ./nix/node_modules.nix {
            hash = hashes.${final.system} or "";
          };
        in
        {
          pi = final.callPackage ./nix/pi.nix {
            inherit node_modules;
          };
        };
    };
}
