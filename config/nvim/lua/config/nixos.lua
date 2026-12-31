-- True on NixOS, where Nix provides the language servers and links this
-- config read-only from the store.
return (vim.uv or vim.loop).fs_stat("/etc/NIXOS") ~= nil
