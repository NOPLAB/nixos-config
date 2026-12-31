{ ... }:

{
  programs.fish = {
    enable = true;
    # Put the fnm-selected Node.js on PATH and follow .node-version/.nvmrc.
    interactiveShellInit = ''
      fnm env --use-on-cd --shell fish | source
    '';
  };
  programs.direnv = {
    enable = true;
    enableFishIntegration = true;
    nix-direnv.enable = true;
  };
  programs.tmux = {
    enable = true;
    extraConfig = builtins.readFile ../../config/tmux/tmux.conf;
  };
}
