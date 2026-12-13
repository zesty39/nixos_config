{
  cacert,
  lib,
  runCommand,
  vocotype,
}:

# The pinned model manager verifies each file against its embedded SHA-256.
runCommand "vocotype-models-${vocotype.version}"
  {
    outputHashMode = "recursive";
    outputHash = "sha256-8o5ZIyQnaDDsjkuRrekcHNzlKAwgmeYphzRkaRW5Jzc=";
    impureEnvVars = lib.fetchers.proxyImpureEnvVars;
  }
  ''
    export HOME="$TMPDIR"
    export NIX_SSL_CERT_FILE="${cacert}/etc/ssl/certs/ca-bundle.crt"
    ${vocotype}/bin/vocotype-model-manager --download --all --cache "$out"
  ''
