{pkgs}:
# Wrapper helps QML find the Qt Positioning plugin.
pkgs.symlinkJoin {
  name = "turtl-quickshell";
  paths = [pkgs.quickshell];
  inherit (pkgs.quickshell) meta;
  nativeBuildInputs = [pkgs.makeWrapper];
  postBuild = ''
    wrapProgram "$out/bin/quickshell" \
      --prefix QML_IMPORT_PATH : ${pkgs.qt6.qtpositioning}/${pkgs.qt6.qtbase.qtQmlPrefix} \
      --prefix QT_PLUGIN_PATH : ${pkgs.qt6.qtpositioning}/${pkgs.qt6.qtbase.qtPluginPrefix}
    ln -sf quickshell "$out/bin/qs"
  '';
}
