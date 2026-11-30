{ self, ... }:
{ ... }:
{
  imports = [
    ./hardware-configuration.nix
  ];

  jofaul = {
    common-desktop.enable = true;
    gnome.enable = true;
    gaming.enable = true;
  };

  boot.initrd.luks.devices."luks-17c91799-3e69-41aa-acb9-5b1bd693938e".device =
    "/dev/disk/by-uuid/17c91799-3e69-41aa-acb9-5b1bd693938e";

  networking.hostName = "gesha";

  # release of the first install, do not change
  system.stateVersion = "26.11";
}
