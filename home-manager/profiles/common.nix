{
  pkgs,
  ...
}:
let
  # TODO temp fix until nixos/nixpkgs/596428 is in unstable
  discord = pkgs.discord.override {
    unwrappedDiscord = pkgs.discord.unwrappedDiscord.overrideAttrs (old: {
      nativeBuildInputs = old.nativeBuildInputs ++ [ pkgs.jq ];
      postInstall = (old.postInstall or "") + ''
        for app in $out/opt/*/; do
          jq --arg root "''${app}modules" '. + { disableUpdater: true, localModulesRoot: $root }' \
            "$app/resources/build_info.json" > build_info.json
          install -m444 build_info.json "$app/resources/build_info.json"
        done
      '';
    });
  };
in
{
  config = {

    jofaul = {
      programs.direnv.enable = true;
      programs.git.enable = true;
      programs.zsh.enable = true;

      nixpkgs-config.enable = true;

      ssh.enable = true;
      nix-index.enable = true;
    };

    # Home-manager nixpkgs config
    nixpkgs = {
      overlays = [ ];
    };

    # Include man-pages
    manual.manpages.enable = true;

    # Install these packages for my user
    home.packages = with pkgs; [
      asciinema # share terminal sessions
      croc # send files
      dnsutils
      glances # cooler htop
      fastfetch # hardware specs
      nil # nix language server
      nix-tree # browse nix dependencies
      nixfmt # TODO: change to "nixfmt" once it is replaced
      openssl
      ripgrep
      # tmux # zellij but older
      unixtools.xxd
      unzip
      usbutils
      zellij # tmux but cooler
    ];

    # file manager but duck
    programs.yazi = {
      enable = true;
      shellWrapperName = "y";
    };

    # Let Home Manager install and manage itself.
    programs.home-manager.enable = true;

    home.stateVersion = "25.05";

  };
}
