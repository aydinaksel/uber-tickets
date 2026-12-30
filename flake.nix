{
  description = "Fetch Uber train tickets into Obsidian and a Cloudflare R2 iCalendar feed";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { self, nixpkgs, git-hooks }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];
      forAllSystems = function: nixpkgs.lib.genAttrs systems (system: function nixpkgs.legacyPackages.${system});

      formatting =
        pkgs:
        git-hooks.lib.${pkgs.stdenv.hostPlatform.system}.run {
          src = ./.;
          hooks.rustfmt.enable = true;
        };

      useBlameIgnoreFile = ''
        if [ -f .git-blame-ignore-revs ]; then
          git config --local blame.ignoreRevsFile .git-blame-ignore-revs
        fi
      '';
    in
    {
      packages = forAllSystems (pkgs: {
        default = pkgs.rustPlatform.buildRustPackage {
          pname = "uber-tickets";
          version = "0.1.0";
          src = ./.;
          cargoLock = {
            lockFile = ./Cargo.lock;
            allowBuiltinFetchGit = true;
          };
          nativeBuildInputs = [ pkgs.pkg-config ];
          buildInputs = [
            pkgs.openssl
            pkgs.aws-lc
          ];
        };
      });

      checks = forAllSystems (pkgs: { formatting = formatting pkgs; });

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          nativeBuildInputs = [ pkgs.pkg-config ];
          buildInputs = [
            pkgs.cargo
            pkgs.rustc
            pkgs.rustfmt
            pkgs.clippy
            pkgs.rust-analyzer
            pkgs.openssl
          ];
          shellHook = (formatting pkgs).shellHook + useBlameIgnoreFile;
        };
      });
    };
}
