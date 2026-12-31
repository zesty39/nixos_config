{ lib, pkgs, ... }:

let
  inherit (pkgs) kicad;
  inherit (kicad.libraries) symbols footprints packages3d;
  # Keep pcbnew on the same Python ABI as the desktop application.
  pythonPath = pkgs.python3.pkgs.makePythonPath kicad.pythonPath;
  pcbnewPython = pkgs.writeShellScript "kicad-python" ''
    export PYTHONPATH="${kicad.src}/${pkgs.python3.sitePackages}:${pythonPath}"
    exec ${pkgs.python3}/bin/python3 "$@"
  '';

  # Codex launches the server through uvx. Scope its runtime to this invocation.
  mcpLauncher = pkgs.writeShellScriptBin "uvx" ''
    if [[ "''${1-}" == mcp-server-kicad ||
          ( "''${1-}" == --no-python-downloads && "''${2-}" == mcp-server-kicad ) ]]; then
      export UV_PYTHON="${pkgs.python3}/bin/python3"
      export KICAD_PYTHON="${pcbnewPython}"
      export PATH="${
        lib.makeBinPath [
          kicad
          pkgs.jdk25
        ]
      }:$PATH"
    fi
    exec ${pkgs.uv}/bin/uvx "$@"
  '';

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
  environment.systemPackages = [
    kicad
    mcpLauncher
  ];
  environment.sessionVariables = withPrefix "KICAD" // withPrefix "KICAD${majorVersion}";
}
