# Copied to hosts/nixos/<hostname>/ by install.sh for new hosts
{...}: {
  imports = [
    ./hardware-configuration.nix
    ./../../../modules/home-manager

    ./../../../modules/nixos/system/boot.nix
    ./../../../modules/nixos/system/store.nix
    ./../../../modules/nixos/system/user.nix
  ];

  default-user.enable = true;

  home-config = {
    enable = true;
    modules = [
      ./../../../modules/home-manager/bash
      ./../../../modules/home-manager/git.nix
      ./../../../modules/home-manager/neovim.nix
      ./../../../modules/home-manager/nh
    ];
  };

  system.stateVersion = "@STATE_VERSION@"; # DO NOT CHANGE
}
