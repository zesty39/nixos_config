{ symlinkJoin, vinput }:

symlinkJoin {
  inherit (vinput) pname version meta;
  paths = [ vinput ];

  postBuild = ''
    # NixOS reads packaged user units from lib/systemd/user.
    mkdir -p "$out/lib/systemd/user"
    ln -s "${vinput}/share/systemd/user/vinput-daemon.service" "$out/lib/systemd/user/"
  '';
}
