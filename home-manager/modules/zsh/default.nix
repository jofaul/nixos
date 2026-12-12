{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.jofaul.programs.zsh;
in
{
  options.jofaul.programs.zsh = {
    enable = lib.mkEnableOption "enable zsh configuration";
  };

  config = lib.mkIf cfg.enable {
    jofaul.programs.starship.enable = true;

    home.shell.enableZshIntegration = true;

    programs.zsh = {
      enable = true;
      autosuggestion.enable = true;
      enableCompletion = true;
      dotDir = "${config.xdg.configHome}/zsh";

      initContent =
        let
          repo-script = pkgs.writeShellScript "repo-script" ''
            set -euo pipefail
            if [ -z "''${1:-}" ]; then
              >&2 echo "error"
              echo .
              exit 1
            fi
            if [ "$1" == "clone" ]; then
              if [ -z "''${2:-}" ]; then
                >&2 echo "Please specify a repository"
                echo .
                exit 1
              fi
              REPO_FULL_NAME="$2"
              REPO_OWNER_PATH=~/repos/"$(dirname "$REPO_FULL_NAME")"
              REPO_FULL_PATH=~/repos/"$2"
              mkdir -p "$REPO_OWNER_PATH"
              if [ -e "$REPO_FULL_PATH" ]; then
                >&2 echo "Path already taken, still cd'ing there..."
                echo "$REPO_FULL_PATH"
                exit 1
              fi
              git clone "git@github.com:$REPO_FULL_NAME.git" "$REPO_FULL_PATH"
              echo "$REPO_FULL_PATH"
              exit 0
            fi
            >&2 echo "Unknown command: " "$1"
            echo .
            exit 1
          '';
        in
        ''
          bindkey "^[[1;5C" forward-word
          bindkey "^[[1;5D" backward-word

          function repo () {
            cd "$(${repo-script} "$@")"
          }

          function update () {
            cd ~/nixos || return 1
            if ! git pull; then
              >&2 echo "git pull failed, aborting update"
              return 1
            fi
            ${pkgs.nixos-rebuild}/bin/nixos-rebuild --sudo switch --flake .
          }

          function fu () {
            cd ~/nixos || return 1
            nix flake update
          }

          function fub () {
            cd ~/nixos || return 1
            nix flake update || return 1
            ${pkgs.nixos-rebuild}/bin/nixos-rebuild --sudo switch --flake .
          }

          function b () {
            cd ~/nixos || return 1
            ${pkgs.nixos-rebuild}/bin/nixos-rebuild --sudo switch --flake .
          }

          function deploy () {
            if [ -z "''${1:-}" ]; then
              >&2 echo "usage: deploy <host>"
              return 1
            fi
            ${pkgs.nixos-rebuild}/bin/nixos-rebuild --sudo switch --flake "$HOME/nixos#$1" --target-host "jonathan@$1"
          }

          function deploy-remote () {
            if [ -z "''${1:-}" ]; then
              >&2 echo "usage: deploy-remote <host>"
              return 1
            fi
            ${pkgs.nixos-rebuild}/bin/nixos-rebuild --sudo switch --flake "$HOME/nixos#$1" --target-host "jonathan@$1" --build-host "jonathan@$1"
          }

          # runs the game in its own prefix under ~/Games/wine/<folder name>
          function wi () {
            if [ ! -f "''${1:-}" ]; then
              >&2 echo "usage: wi <game.exe> [args...]"
              return 1
            fi
            local exe dir prefix rel
            exe="$(realpath "$1")"
            dir="$(dirname "$exe")"
            shift
            if [[ "$exe" == "$HOME/Games/wine/"*/* ]]; then
              # exe was installed into an existing prefix, so keep using that one
              rel="''${exe#$HOME/Games/wine/}"
              prefix="$HOME/Games/wine/''${rel%%/*}"
            else
              prefix="$HOME/Games/wine/$(basename "$dir")"
            fi
            mkdir -p "$HOME/Games/wine"
            >&2 echo "WINEPREFIX=$prefix"
            # old games often expect to be started from their own directory
            (cd "$dir" && WINEPREFIX="$prefix" wine "$exe" "$@")
          }
        '';

      history = {
        expireDuplicatesFirst = true;
        ignoreSpace = false;
        size = 20000;
        save = 15000;
        share = true;
      };

      plugins = [
        {
          name = "fast-syntax-highlighting";
          file = "fast-syntax-highlighting.plugin.zsh";
          src = "${pkgs.zsh-fast-syntax-highlighting}/share/zsh/plugins/fast-syntax-highlighting";
        }
        {
          name = "zsh-nix-shell";
          file = "nix-shell.plugin.zsh";
          src = "${pkgs.zsh-nix-shell}/share/zsh-nix-shell";
        }
        {
          name = "zsh-bd";
          file = "bd.plugin.zsh";
          src = "${pkgs.zsh-bd}/share/zsh-bd";
        }
      ];

      shellAliases = {
        ## Nix

        # switching within a flake repository
        frb = "${pkgs.nixos-rebuild}/bin/nixos-rebuild --sudo switch --flake";

        # always execute nixos-rebuild with sudo for switching
        nixos-rebuild = "${pkgs.nixos-rebuild}/bin/nixos-rebuild --sudo";

        # list syslinks into nix-store
        nix-list = "${pkgs.nix}/bin/nix-store --gc --print-roots";

        # nix-shell
        ns = "nix-shell -p";

        ## Systemd

        # show journalctl logs for a service
        logs = "${pkgs.systemd}/bin/journalctl -feau";

        ## lsd

        l = "lsd -1";
        ll = "lsd -l";
        la = "lsd -lA";
        lla = "lsd -lA";
        lt = "lsd --tree";
        lta = "lsd -A --tree";

        ## Default Parameters

        lsblk = "${pkgs.util-linux}/bin/lsblk -o name,mountpoint,label,size,type,uuid";

        # General Purpose

        c = "code .";
        q = "exit";
        r = "${pkgs.trashy}/bin/trash";

        ## Important

        uwu = "sudo";
        please = "sudo";
        sduo = "sudo";
        suod = "sudo";
        cope = "code";
      };
    };

    programs = {
      # cooler cat
      bat.enable = true;

      # cooler htop
      btop.enable = true;

      # dir colors for ls and lsd
      dircolors.enable = true;

      # cooler top
      htop = {
        enable = true;
        settings = {
          show_cpu_frequency = true;
          show_cpu_temperature = true;
          show_cpu_usage = true;
          show_program_path = true;
          tree_view = false;
        };
      };

      # json processor
      jq.enable = true;

      # cooler ls
      lsd = {
        enable = true;
        # currently this option only sets default aliases
        # I'm turning it off because I don't want to override "ls"
        # and I prefer different shortcuts for some functions
        enableZshIntegration = false;
        settings = {
          icons.when = "never";
          blocks = [
            "permission"
            "links"
            "user"
            "group"
            "size"
            "date"
            "git"
            "name"
          ];
          date = "+%Y-%m-%d %H:%M";
          indicators = true;
          hyperlink = "auto";
        };
      };

      # cooler cd
      zoxide = {
        enable = true;
        options = [ "--cmd cd" ];
      };
    };
  };
}
