# NixOS configurations

Run these commands from the repository root on NixOS with flakes enabled.

| Task | Command |
| --- | --- |
| Build and verify both hosts | `nix run .#check-hosts` |
| Build the current host without switching | `nix run .#switch-current -- --build-only` |
| Build GTi13-Ultra | `nixos-rebuild build --flake .#gti13-ultra` |
| Build XPS13 | `nixos-rebuild build --flake .#xps13` |
| Build and activate the current host | `nix run .#switch-current` |

Switching requires a Niri session and desktop authentication. It also sets the new configuration as the boot default.
