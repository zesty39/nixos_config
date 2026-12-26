{ lib, pkgs, ... }:

let
  inherit (pkgs) kicad;
  inherit (kicad.libraries) symbols footprints packages3d;
  majorVersion = lib.versions.major kicad.version;
  resourceDirs = {
    SYMBOL_DIR = "${symbols}/share/kicad/symbols";
    FOOTPRINT_DIR = "${footprints}/share/kicad/footprints";
    # Use the wrapper's merged directory with templates and both library tables.
    TEMPLATE_DIR = "${kicad.template_dir}";
    "3DMODEL_DIR" = "${packages3d}/share/kicad/3dmodels";
  };
  withPrefix =
    prefix: lib.mapAttrs' (name: value: lib.nameValuePair "${prefix}_${name}" value) resourceDirs;
in
{
  environment.systemPackages = [ pkgs.kicad ];
  environment.sessionVariables = withPrefix "KICAD" // withPrefix "KICAD${majorVersion}";

  # Expose pcbnew from the same KiCad build as the desktop application.
  development.python.extraPaths = [
    "${pkgs.kicad.src}/${pkgs.python3.sitePackages}"
  ];
}
