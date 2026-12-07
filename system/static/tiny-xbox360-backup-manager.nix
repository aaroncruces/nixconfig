{ appimageTools, fetchurl, lib }:

let
  pname = "tiny-xbox360-backup-manager";
  version = "0.18.0";
  appId = "fr.dechriste.TinyXbox360BackupManager";
  src = fetchurl {
    url = "https://github.com/jeanmatthieud/TinyXbox360BackupManager/releases/download/v${version}/TinyXbox360BackupManager-v${version}-linux-x86_64.AppImage";
    hash = "sha256-A+44FMNs66d8RJtWioJWR6avu1FeRH0M56pTvLRz20U=";
  };
  appimageContents = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  # Allow Bubblewrap to fall back to the home directory if the working directory is unavailable.
  chdirToPwd = false;

  extraInstallCommands = ''
    install -Dm644 ${appimageContents}/${appId}.desktop "$out/share/applications/${appId}.desktop"
    substituteInPlace "$out/share/applications/${appId}.desktop" \
      --replace-fail 'Exec=TinyXbox360BackupManager' 'Exec=${pname}'
    cp -r ${appimageContents}/usr/share/icons "$out/share/icons"
  '';

  meta = {
    description = "Xbox 360 game backup manager";
    homepage = "https://github.com/jeanmatthieud/TinyXbox360BackupManager";
    license = lib.licenses.gpl3Only;
    mainProgram = pname;
    platforms = [ "x86_64-linux" ];
  };
}
