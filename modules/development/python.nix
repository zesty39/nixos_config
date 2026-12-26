{ config, lib, pkgs, ... }:

let
  inherit (config.development.python) extraPaths;
  python =
    if extraPaths == [ ] then
      pkgs.python3
    else
      pkgs.python3.buildEnv.override {
        permitUserSite = true;
        makeWrapperArgs = [
          "--prefix PYTHONPATH : ${lib.concatStringsSep ":" extraPaths}"
        ];
      };
in
{
  options.development.python.extraPaths = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    description = "Additional module search paths for the system Python interpreter.";
  };

  config.environment.systemPackages = [
    python
    pkgs.pyright
    pkgs.uv
  ];
}
