{
  bash,
  fetchFromGitHub,
  fprintd,
  libfprint,
  opencv,
}:

let
  driver = fetchFromGitHub {
    owner = "AndyHazz";
    repo = "goodix53x5-libfprint";
    rev = "44009774279e99343e117845232ec718cb2fb270";
    hash = "sha256-OBLxQfHUbXTwNEq/Yvrp9jrh0kTEpp3eHSKV2WCp/l8=";
  };
in
fprintd.override {
  libfprint = libfprint.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      # Apply the integration before copying driver sources.
      patch --dry-run -p1 < ${./meson-integration.patch}
      patch -p1 < ${./meson-integration.patch}
      ${bash}/bin/bash ${driver}/install.sh .
      grep -Fq "'goodix53x5' :" libfprint/meson.build
      grep -Fq "goodix53x5-commands.c" libfprint/meson.build
      grep -Fq "link_with: [libfprint_private, libsigfm]" libfprint/meson.build
      grep -Fq "link_with: [libfprint_drivers, libfprint_private, libsigfm]" libfprint/meson.build
      grep -Fq "dependencies: deps + [opencv_dep]" libfprint/meson.build
      grep -Fq "'goodix53x5': { 'helper': ['openssl'] }" meson.build
      substituteInPlace libfprint/drivers/goodix53x5/goodix53x5-session.c \
        --replace-fail '#define GOODIX_OPEN_FDT_MAX_RETRIES 2' '#define GOODIX_OPEN_FDT_MAX_RETRIES 10' \
        --replace-fail 'fpi_ssm_jump_to_state (ssm, GOODIX_OPEN_FDT_TX_ON_2);' 'fpi_ssm_jump_to_state_delayed (ssm, GOODIX_OPEN_FDT_TX_ON_2, 100);'
    '';
    buildInputs = (old.buildInputs or [ ]) ++ [ opencv ];
  });
}
