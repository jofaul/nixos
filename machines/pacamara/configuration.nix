{ self, ... }:
{ ... }:
{
  imports = [
    ./hardware-configuration.nix
  ];

  jofaul = {
    laptop-server.enable = true;
    gnome.enable = true;
    docker.enable = true;
    homeassistant.enable = true;
  };

  networking.hostName = "pacamara";

  # release of the first install, do not change
  system.stateVersion = "25.05";
}
