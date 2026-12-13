{
  name,
  writeShellApplication,
  coreutils,
  gnused,
}:

writeShellApplication {
  inherit name;
  runtimeInputs = [
    coreutils
    gnused
  ];
  text = builtins.readFile ./host-tools.sh;
}
