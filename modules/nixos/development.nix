{ pkgs, ... }:

{
  virtualisation.docker.enable = true;

  # Run prebuilt dynamic binaries such as fnm-installed Node.js.
  programs.nix-ld.enable = true;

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

    bun
    # Node.js versions are managed per user with fnm.
    fnm
    pnpm

    uv

    # Provides cargo/rustc proxies; pick toolchains with rustup.
    rustup

    probe-rs-tools
    usbutils

    vim
    wget
  ];
}
