{
  description = "NixOS configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    home-manager.url = "github:nix-community/home-manager/release-26.05";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    nixos-wsl.url = "github:nix-community/NixOS-WSL/main";
    nixos-wsl.inputs.nixpkgs.follows = "nixpkgs";

    llm-agents.url = "github:numtide/llm-agents.nix";
    nix-ros-overlay.url = "github:lopsided98/nix-ros-overlay/master";
  };

  outputs = { nixpkgs, home-manager, ... }@inputs:
    let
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

      mkHost = modules: nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs; };
        modules = [ { nixpkgs.overlays = [ overlay ]; } ] ++ modules ++ homeManager;
      };
    in
    {
      overlays.default = overlay;

      packages.x86_64-linux =
        let
          pkgs = import nixpkgs {
            system = "x86_64-linux";
            overlays = [ overlay ];
            config.allowUnfree = true;
          };
        in
        { inherit (pkgs) tern solidcraft bottles-office; };

      devShells.x86_64-linux.ros2-humble =
        inputs.nix-ros-overlay.devShells.x86_64-linux.example-ros2-desktop-humble;

      devShells.x86_64-linux.tex = import ./devshells/tex.nix {
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
      };

      nixosConfigurations.nixos = mkHost [ ./hosts/v3 ];

      nixosConfigurations.wsl = mkHost [
        inputs.nixos-wsl.nixosModules.default
        ./hosts/wsl
      ];
    };
}
