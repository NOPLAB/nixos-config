{ pkgs, ... }:

{
  virtualisation.docker.enable = true;

  environment.systemPackages = with pkgs; [
    git
    git-lfs
    gh
    neovim
    tree-sitter
    gcc
    gnumake
    curl
    ripgrep
    unzip
    lua-language-server
    stylua

    nodejs
    bun
    fnm
    pnpm

    uv

    # Provides cargo/rustc proxies; pick toolchains with rustup.
    rustup

    probe-rs-tools
    usbutils

  ];
}
