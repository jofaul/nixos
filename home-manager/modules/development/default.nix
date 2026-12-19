{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.jofaul.programs.development;
in
{
  options.jofaul.programs.development = {
    android = lib.mkEnableOption "enable Android";
    java = lib.mkEnableOption "enable Java";
    python = lib.mkEnableOption "enable Python";
    vibecoding = lib.mkEnableOption "enable Vibecoding";
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.android {
      home.sessionVariables = {
        ANDROID_HOME = "${config.home.homeDirectory}/.android/sdk"; # because fuck whoever decided to name that folder "Android" instead of ".android"
      };

      home.packages = with pkgs; [
        android-studio
        android-tools
        dbeaver-bin # usually needed with android stuff
      ];
    })
    (lib.mkIf cfg.java {
      home.packages = with pkgs; [
        intellij-idea
      ];
    })
    (lib.mkIf cfg.python {
      home.packages = with pkgs; [
        (python3.withPackages (
          ps: with ps; [
            requests
            numpy
            jupyter
          ]
        ))
      ];
    })
    (lib.mkIf cfg.vibecoding {
      home.packages = with pkgs; [
        claude-agent-acp
        mistral-vibe
        wl-clipboard
      ];

      programs.claude-code = {
        enable = true;
        # Claude Code writes to settings.json itself, so only merge the declared keys into it
        mutableSettings = true;
        rulesDir = ./claude-rules;
        settings.statusLine = {
          type = "command";
          command = lib.getExe (
            pkgs.writeShellApplication {
              name = "claude-statusline";
              runtimeInputs = with pkgs; [
                curl
                git
                jq
              ];
              # the script relies on failing tests and unset variables being harmless
              bashOptions = [ ];
              # the F_* colors are assigned dynamically from the C_* ones
              excludeShellChecks = [
                "SC2034"
                "SC2153"
              ];
              text = builtins.readFile ./claude-statusline.sh;
            }
          );
          refreshInterval = 1;
        };
      };
    })
  ];
}
