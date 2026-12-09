{
  betternix,
  config,
  lib,
  pkgs,
  sops-nix,
  ...
}:
let
  cfg = config.jofaul.work;
in
{
  imports = [
    betternix.nixosModules.default
    sops-nix.nixosModules.default
  ];

  options.jofaul.work = {
    enable = lib.mkEnableOption "activate work";
  };

  config = lib.mkIf cfg.enable {

    betternix = {
      hosts.enable = true;
      java.enable = true;
      postgresql.enable = true;
      trusted-certificates.enable = true;
      azure-vpn.enable = true;
      username = "jonathan";
    };

    jofaul.displaylink.enable = true;

    # give up and use nix-ld, to fix the aapt2 gradle issues
    programs.nix-ld.enable = true;

    environment.systemPackages = with pkgs; [
      keystore-explorer
    ];

    environment.variables = {
      JAVA_HOME = "/etc/static/bettertec/jdk_25";
      GRADLE_LOCAL_JAVA_HOME = "/etc/static/bettertec/jdk_25";
    };
  };
}
