{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.jofaul.displaylink;
in
{
  options.jofaul.displaylink = {
    enable = lib.mkEnableOption "activate displaylink support";
  };

  config = lib.mkIf cfg.enable {
    services.xserver.videoDrivers = [ "displaylink" ];
    # auto-start the service
    systemd.services.dlm.wantedBy = [ "multi-user.target" ];
    # downloading this means agreeing to their EULA
    nixpkgs.overlays = [
      (_: prev: {
        displaylink = prev.displaylink.overrideAttrs {
          src = pkgs.fetchurl {
            name = "displaylink-630.zip";
            url = "https://www.synaptics.com/sites/default/files/exe_files/2026-06/DisplayLink%20USB%20Graphics%20Software%20for%20Ubuntu6.3-EXE.zip";
            hash = "sha256-cmmFbHUnBgxRMhXOG1o2/vB02Oicq4m8qxPfNCrM4Jg=";
          };
        };
      })
    ];
  };
}
