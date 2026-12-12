{ writeShellApplication, nix, bash, bubblewrap, coreutils, gnused }:

writeShellApplication {
  name = "nix-temp-run";
  runtimeInputs = [ nix coreutils gnused ];
  runtimeEnv = {
    BASH_BIN = "${bash}/bin/bash";
    BWRAP_BIN = "${bubblewrap}/bin/bwrap";
  };
  text = builtins.readFile ./nix-temp-run.sh;
}
