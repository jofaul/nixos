# nixos

## Resources

* [NixOS manual](https://nixos.org/nixos/manual/)
* [NixOS search options](https://search.nixos.org/options)
* [NixOS search packages](https://search.nixos.org/packages)
* [Home Manager manual](https://nix-community.github.io/home-manager/)
* [Home Manager options](https://rycee.gitlab.io/home-manager/options.html)
* [Blog post about different Nix commands](https://mayniklas.de/posts/linux/nixos/2023-07-22-nix-commands/)

## Commands

Hosts: `canephora`, `gesha`, `pacamara`. The examples use `gesha` and `pacamara`.

### Updating the current machine
- `update`: jumps to `~/nixos`, runs `git pull`, then rebuilds and switches the current machine. Aborts if `git pull` fails (e.g. uncommitted changes or conflicts).
- `frb .`: rebuilds and switches the current machine from the flake in the current directory. The hostname picks the configuration.
- `frb .#gesha`: same, but with an explicit host configuration.
- `fu`: jumps to `~/nixos` and runs `nix flake update` (no rebuild).
- `fub`: jumps to `~/nixos`, runs `git pull` (aborts if it fails), `nix flake update`, then rebuilds and switches.

### Building and testing without switching
- `nixos-rebuild build --flake .#gesha`: builds gesha's system into `./result` without activating it. Good for checking that a change builds.
- `nixos-rebuild test --flake .#gesha`: activates the new config now but doesn't add a boot entry, so a reboot goes back to the previous generation.
- `nix eval --raw .#nixosConfigurations.pacamara.config.system.build.toplevel.drvPath`: only evaluates pacamara's config. This is the fastest way to catch Nix errors, and it works for any host from any machine.
- `nix eval .#nixosConfigurations.pacamara.config.networking.hostName`: prints a single option value of a host's final config.

### Deploying to another machine
- `deploy pacamara`: builds pacamara's config from `~/nixos` locally, copies it over SSH to `jonathan@pacamara` and switches to it there.
- `deploy-remote pacamara`: same, but builds on pacamara itself.

What these do under the hood:
- `nixos-rebuild switch --flake .#pacamara --target-host jonathan@pacamara`: builds pacamara's config locally, copies it over SSH, and switches pacamara to it. `--sudo` is already in the `nixos-rebuild` alias.
- `nixos-rebuild switch --flake .#pacamara --target-host jonathan@pacamara --build-host jonathan@pacamara`: same, but builds on pacamara itself.

### Flake maintenance
- `nix flake update`: updates all inputs in `flake.lock` (CI also opens a weekly PR for this).
- `nix flake update home-manager`: updates only one input.
- `nix fmt`: formats all Nix files with nixfmt.

### Gaming (gesha)
- `wi path/to/game.exe [args]`: runs the `.exe` with Wine in its own prefix `~/Games/wine/<name of the exe's folder>`, starting from the exe's directory. If the exe is already inside a prefix (e.g. a game installed via `wi setup.exe`), that prefix is used.
- `WINEPREFIX=~/Games/wine/<name> winetricks d3dx9 vcrun2008`: installs missing runtimes (DirectX, Visual C++, ...) into a game's prefix.
- `nix-shell -p wineWow64Packages.stable --run "wine game.exe"`: runs an exe with Wine on a machine without the gaming module.
- `sudo waydroid init` (once, add `-s GAPPS` for Google Play), then `waydroid session start &`, `waydroid show-full-ui` and `waydroid app install foo.apk`: runs Android apps.

### Inspecting
- `nix-tree $(nix build --no-link --print-out-paths .#nixosConfigurations.gesha.config.system.build.toplevel)`: browses gesha's dependency tree interactively, e.g. to find out why something is in the closure.
- `nix store diff-closures /run/current-system ./result`: after a `nixos-rebuild build`, shows which package versions change compared to the running system.
- `nixos-rebuild list-generations`: lists the system generations on the current machine.