{
  config,
  lib,
  ...
}:
let
  cfg = config.jofaul.homeassistant;
in
{
  options.jofaul.homeassistant = {
    enable = lib.mkEnableOption "activate homeassistant";
  };

  config = lib.mkIf cfg.enable {
    virtualisation.oci-containers = {

      backend = "docker";

      containers.homeassistant = {
        image = "ghcr.io/home-assistant/home-assistant:stable";
        pull = "always";
        volumes = [
          "home-assistant:/config"
          "/etc/localtime:/etc/localtime:ro"
        ];
        environment.TZ = "Europe/Berlin";
        extraOptions = [
          "--network=host"
          "--cap-add=NET_ADMIN"
          "--cap-add=NET_RAW"
        ];
      };

      containers.matter-server = {
        dependsOn = [ "homeassistant" ];

        image = "ghcr.io/home-assistant-libs/python-matter-server:stable";
        pull = "always";
        volumes = [
          "matter-server-data:/data"
          # needed for commissioning devices over bluetooth
          "/run/dbus:/run/dbus:ro"
        ];
        extraOptions = [
          "--network=host"
          "--env"
          "MATTERMGR_LISTEN_HOST=0.0.0.0"
          "--env"
          "MATTERMGR_LISTEN_PORT=5580"
        ];
      };
    };

    # with pull = "always", starting fails until DNS is up, which can be after network-online.target
    systemd.services =
      lib.genAttrs [ "docker-homeassistant" "docker-matter-server" ] (_: {
        startLimitIntervalSec = 0;
        serviceConfig.RestartSec = "10s";
      });

    networking.firewall.allowedTCPPorts = [ 8123 ];
    # mDNS, used for device discovery
    networking.firewall.allowedUDPPorts = [ 5353 ];
  };
}
