{
  description = "NixOS configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    home-manager.url = "github:nix-community/home-manager/release-26.05";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    nixos-wsl.url = "github:nix-community/NixOS-WSL/main";
    nixos-wsl.inputs.nixpkgs.follows = "nixpkgs";

    # Uses its own nixpkgs: it needs newer libraries than the stable release has.
    caelestia-shell.url = "github:caelestia-dots/shell/v2.7.0";

    # Follows our nixpkgs: it only patches a release binary, so no second copy is needed.
    arke-packages.url = "github:Koimsurai/arke-packages";
    arke-packages.inputs.nixpkgs.follows = "nixpkgs";

    llm-agents.url = "github:numtide/llm-agents.nix";
    hermes.url = "github:NousResearch/hermes-agent/v1.1.2";
    nix-ros-overlay.url = "github:lopsided98/nix-ros-overlay/master";
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      ...
    }@inputs:
    let
      system = "x86_64-linux";

      pkgs = import nixpkgs {
        inherit system;
        overlays = [ overlay ];
        config.allowUnfree = true;
      };

      homeManager = [
        home-manager.nixosModules.home-manager

        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.backupFileExtension = "before-home-manager";
          home-manager.users.nop = import ./home/nop;
          home-manager.extraSpecialArgs = { inherit inputs; };
        }
      ];

      overlay = import ./overlays inputs;

      mkHost =
        modules:
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs; };
          modules = [ { nixpkgs.overlays = [ overlay ]; } ] ++ modules ++ homeManager;
        };
    in
    {
      overlays.default = overlay;

      packages.${system} = { inherit (pkgs) tern solidcraft bottles-office; };

      # nix fmt: format every .nix file with nixfmt.
      formatter.${system} = pkgs.nixfmt-tree;

      # nix flake check: formatting plus a full build of every host.
      checks.${system} = {
        formatting = pkgs.runCommand "check-formatting" { nativeBuildInputs = [ pkgs.nixfmt ]; } ''
          cd ${self}
          find . -name '*.nix' -exec nixfmt --check {} +
          touch $out
        '';
      }
      // builtins.mapAttrs (_: host: host.config.system.build.toplevel) self.nixosConfigurations;

      devShells.x86_64-linux.ros2-humble =
        inputs.nix-ros-overlay.devShells.x86_64-linux.example-ros2-desktop-humble;

      devShells.x86_64-linux.tex = import ./devshells/tex.nix {
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
      };

      nixosConfigurations.nopp-v3 = mkHost [ ./hosts/v3 ];

      nixosConfigurations.wsl = mkHost [
        inputs.nixos-wsl.nixosModules.default
        ./hosts/wsl
      ];
    };
}
