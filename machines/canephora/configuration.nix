{ self, ... }:
{ ... }:
{
  imports = [
    ./hardware-configuration.nix
  ];

  jofaul = {
    common-desktop.enable = true;
    gnome.enable = true;
    docker.enable = true;
    work.enable = true;
  };

  networking.hostName = "canephora";

  # release of the first install, do not change
  system.stateVersion = "25.11";
}
