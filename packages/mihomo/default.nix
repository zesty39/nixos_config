{
  coreutils,
  gnused,
  mihomo,
  symlinkJoin,
  writeShellApplication,
}:

let
  generator = writeShellApplication {
    name = "mihomo-gen-config";
    runtimeInputs = [
      coreutils
      gnused
      mihomo
    ];
    runtimeEnv.MIHOMO_TEMPLATE = "${./template.yaml}";
    text = builtins.readFile ./mihomo-gen-config.sh;
  };
in
symlinkJoin {
  name = "mihomo-${mihomo.version}";
  paths = [
    mihomo
    generator
  ];
  passthru.template = ./template.yaml;
  meta.mainProgram = "mihomo";
}
