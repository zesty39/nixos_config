{
  lib,
  stdenvNoCC,
  makeWrapper,
  python3,
  freerdp,
  zenity,
  libnotify,
  lua5_4,
  desktop-file-utils,
}:

let
  python = python3.withPackages (ps: [ ps.secretstorage ]);
  waylandClient = freerdp.override { withWaylandSupport = true; };
  clientLibrary = "${waylandClient}/lib/libfreerdp-client3.so.3";
in
stdenvNoCC.mkDerivation {
  pname = "noctalia-rdp-connect";
  version = "0.1.0";
  src = ./.;

  nativeBuildInputs = [ makeWrapper ];
  nativeCheckInputs = [
    lua5_4
    desktop-file-utils
  ];
  dontBuild = true;
  doCheck = true;

  checkPhase = ''
    runHook preCheck
    export RDP_CONNECT_CLIENT_LIBRARY=${clientLibrary}
    PYTHONDONTWRITEBYTECODE=1 ${lib.getExe python} -m unittest discover
    lua test_panel.lua panel.luau
    desktop-file-validate noctalia-rdp-connect.desktop
    test -x ${lib.getExe' waylandClient "wlfreerdp"}
    runHook postCheck
  '';

  installPhase = ''
    runHook preInstall
    install -Dm644 -t "$out/libexec/rdp-connect" rdp_connect.py
    install -Dm644 -t "$out/share/noctalia/plugins/rdp-connect" plugin.toml panel.luau
    install -Dm644 -t "$out/share/applications" noctalia-rdp-connect.desktop
    makeWrapper ${lib.getExe python} "$out/bin/noctalia-rdp-connect" \
      --add-flags "$out/libexec/rdp-connect/rdp_connect.py" \
      --set RDP_CONNECT_CLIENT_LIBRARY "${clientLibrary}" \
      --prefix PATH : "${
        lib.makeBinPath [
          waylandClient
          zenity
          libnotify
        ]
      }"
    runHook postInstall
  '';

  meta.mainProgram = "noctalia-rdp-connect";
}
