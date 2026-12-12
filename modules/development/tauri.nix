{ lib, pkgs, ... }:

let
  tauriLibraries = with pkgs; [
    libayatana-appindicator
    librsvg
    openssl
    webkitgtk_4_1
  ];
in
{
  environment.systemPackages = [ pkgs.cargo-tauri ] ++ tauriLibraries;

  environment.sessionVariables.PKG_CONFIG_PATH =
    let
      libraries = lib.closePropagation tauriLibraries;
    in
    lib.concatMapStringsSep ":" (path: lib.makeSearchPathOutput "dev" path libraries) [
      "lib/pkgconfig"
      "share/pkgconfig"
    ];
}
