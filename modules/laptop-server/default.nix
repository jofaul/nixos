{
  config,
  lib,
  ...
}:
let
  cfg = config.jofaul.laptop-server;
in
{
  options.jofaul.laptop-server = {
    enable = lib.mkEnableOption "keeps the laptop awake with lid closed";
  };

  config = lib.mkIf cfg.enable {

    jofaul = {
      common-server.enable = true;
    };

    services.logind.settings.Login = {
      # Do not suspend when the lid is closed.
      HandleLidSwitch = "ignore";
      HandleLidSwitchExternalPower = "ignore";
      HandleLidSwitchDocked = "ignore";

      # Ignore power keys etc.
      HandlePowerKey = "ignore";
      HandleSuspendKey = "ignore";
      HandleHibernateKey = "ignore";
    };

    # Disable sleep
    systemd.targets.sleep.enable = false;

    # Stop the GDM login screen from suspending when idle.
    services.displayManager.gdm.autoSuspend = false;

    # Wi-Fi power save delays/drops multicast and unicast, which breaks Matter/Thread
    networking.networkmanager.wifi.powersave = false;
  };
}
