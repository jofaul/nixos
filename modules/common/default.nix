{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.jofaul.common;
in
{
  options.jofaul.common = {
    enable = lib.mkEnableOption "contains configuration that is common to all systems";
  };

  config = lib.mkIf cfg.enable {
    programs.zsh.enable = true;

    jofaul = {
      locale.enable = true;
      nix-common.enable = true;
      openssh.enable = true;
      user = {
        jonathan.enable = true;
        root.enable = true;
      };
    };

    boot.loader = {
      systemd-boot.enable = true;
      systemd-boot.configurationLimit = 10;
      efi.canTouchEfiVariables = true;
    };

    # being able to build aarch64 stuff
    boot.binfmt.emulatedSystems = [ "aarch64-linux" ];
    boot.supportedFilesystems = [ "ntfs" ];

    networking.networkmanager = {
      enable = true;
      plugins = with pkgs; [ networkmanager-openvpn ];
    };

    # disable NetworkManager wait-online
    # https://github.com/NixOS/nixpkgs/issues/180175
    systemd.services.NetworkManager-wait-online.enable = lib.mkForce false;
    systemd.services.systemd-networkd-wait-online.enable = lib.mkForce false;

    services.xserver.xkb = {
      layout = "de";
      variant = "";
      options = "caps:none";
    };
    console.keyMap = "de";

    services.libinput.enable = true;

    services.udev.packages = with pkgs; [
      qmk-udev-rules
    ];

    environment.systemPackages = with pkgs; [
      dnsutils
      git
      vim
      wget
      fd
    ];
  };
}
