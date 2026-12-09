# Local packages from pkgs/. Used by NixOS and Home Manager through
# nixpkgs.overlays, and exported as `nix build .#<name>`.
inputs: final: prev:

{
  # Newer nixpkgs pinned by llm-agents in flake.lock: Linux ChatGPT,
  # supported WinBoat Electron, and Office-capable Bottles.
  newerPkgs = import inputs.llm-agents.inputs.nixpkgs {
    inherit (final.stdenv.hostPlatform) system;
    config.allowUnfree = true;
  };

  tern = final.callPackage ../pkgs/tern.nix { };
  solidcraft = final.callPackage ../pkgs/solidcraft.nix { };
  bottles-office = final.newerPkgs.callPackage ../pkgs/bottles.nix { };
}
