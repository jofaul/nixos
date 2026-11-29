{
  betternix,
  config,
  lib,
  pkgs,
  system-config,
  ...
}:
let
  cfg = config.jofaul.work;
in
{
  imports = [ betternix.homeModules.default ];

  options.jofaul.work = {
    enable = lib.mkEnableOption "enable work stuff" // {
      # follow the machine-level jofaul.work.enable, but only for my user (not root)
      default = system-config.jofaul.work.enable && config.home.username == "jonathan";
    };
  };

  config = lib.mkIf cfg.enable {
    betternix = {
      ssh.enable = true;
      packages.enable = true;
    };
    
    programs.git.includes = [
      {
        condition = "gitdir:~/source/";
        contents = {
          user.name = "Jonathan Faulkner";
          user.email = "jf@bettertec-services.com";
        };
      }
    ];

    # fix for git config issue in idea programs
    home.file = {
      # home-manager wrongly thinks it doesn't manage (and thus shouldn't clobber) this file due to the activation script
      ".ssh/config".force = true;
    };

    home.packages = [
      pkgs.element-desktop
    ];

    home.activation = {
      # https://github.com/nix-community/home-manager/issues/322
      fixSshPermissions = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
        run install -d -m 0700 "$HOME/.ssh"
        if [ -L "$HOME/.ssh/config" ]; then
          src="$(readlink -f "$HOME/.ssh/config")"
          run rm -f "$HOME/.ssh/config"
          run install -m 0600 "$src" "$HOME/.ssh/config"
        fi
      '';
    };
  };

}
