{pkgs, ...}: {
  default-user.extraGroups = ["docker"];

  virtualisation = {
    containers.enable = true;
    docker = {
      enable = true;
      daemon.settings = {
        log-driver = "local";
      };
    };
  };

  environment.systemPackages = [pkgs.lazydocker];
}
