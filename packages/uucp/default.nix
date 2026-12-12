{ uucp }:

uucp.overrideAttrs (old: {
  patches = (old.patches or [ ]) ++ [ ./cu-no-flow-control.patch ];
  postPatch = (old.postPatch or "") + ''
    substituteInPlace policy.h \
      --replace-fail '/* #define LOCKDIR "/var/lock" */' '#define LOCKDIR "/run/lock/uucp"'
  '';
  postInstall = (old.postInstall or "") + ''
    mkdir -p "$out/lib/tmpfiles.d"
    echo 'd /run/lock/uucp 0775 root dialout - -' > "$out/lib/tmpfiles.d/uucp.conf"
  '';
})
