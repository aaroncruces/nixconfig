{ appimageTools, fetchurl, lib }:

let
  pname = "tiny-wii-backup-manager";
  version = "6.2.0";
  appId = "it.mq1.TinyWiiBackupManager";
  src = fetchurl {
    url = "https://github.com/mq1/TinyWiiBackupManager/releases/download/v${version}/TinyWiiBackupManager-v${version}-linux-x86_64.AppImage";
    hash = "sha256-wHr4rak5G+5cCCxjyws//UJwFf1tgxpFP0tz1ZikTQU=";
  };
  appimageContents = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  extraInstallCommands = ''
    install -Dm644 ${appimageContents}/${appId}.desktop "$out/share/applications/${appId}.desktop"
    substituteInPlace "$out/share/applications/${appId}.desktop" \
      --replace-fail 'Exec=TinyWiiBackupManager' 'Exec=${pname}'
    cp -r ${appimageContents}/usr/share/icons "$out/share/icons"
  '';

  meta = {
    description = "Wii and GameCube game backup and homebrew manager";
    homepage = "https://github.com/mq1/TinyWiiBackupManager";
    license = lib.licenses.gpl3Only;
    mainProgram = pname;
    platforms = [ "x86_64-linux" ];
  };
}
