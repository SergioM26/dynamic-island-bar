{
  lib,
  stdenvNoCC,
  makeWrapper,
  quickshell,
  bash,
  coreutils,
  findutils,
  settingsFile ? null,
}:

stdenvNoCC.mkDerivation {
  pname = "dibar";
  version = "0.1.0";

  src = ../.;

  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/dibar
    mkdir -p $out/bin

    cp -r \
      Assets \
      Components \
      Config \
      Controllers \
      Controls \
      Services \
      Views \
      Lock \
      Island.qml \
      IslandSurface.qml \
      ScreenCorners.qml \
      lock.qml \
      shell.qml \
      $out/share/dibar/

    ${lib.optionalString (settingsFile != null) ''
      cp ${settingsFile} $out/share/dibar/Config/Settings.qml
    ''}

    makeWrapper ${quickshell}/bin/qs $out/bin/dibar-lock \
      --add-flags "-p $out/share/dibar/lock.qml" \
      --prefix PATH : ${lib.makeBinPath [ coreutils ]}

    makeWrapper ${quickshell}/bin/qs $out/bin/dibar \
      --add-flags "-p $out/share/dibar" \
      --set DIBAR_QS ${quickshell}/bin/qs \
      --prefix PATH : ${
        lib.makeBinPath [
          bash
          coreutils
          findutils
        ]
      }

    runHook postInstall
  '';

  meta = {
    description = "Dynamic Island-style shell for Hyprland";
    homepage = "https://github.com/SergioM26/dynamic-island-bar";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "dibar";
  };
}
