# Arke is the everyday file manager. Dolphin stays installed as part of Plasma.
{
  config,
  inputs,
  lib,
  ...
}:

{
  imports = [ inputs.arke-packages.nixosModules.default ];

  config = lib.mkIf config.profiles.desktop.enable {
    programs.arke.enable = true;

    xdg.mime.defaultApplications."inode/directory" = "io.github.koimsurai.Arke.desktop";
  };
}
