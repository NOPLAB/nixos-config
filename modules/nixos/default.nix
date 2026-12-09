{ ... }:

{
  imports = [
    ./networking.nix
    ./desktop
    ./locale.nix
    ./users.nix
    ./nix.nix
    ./development.nix
  ];
}
