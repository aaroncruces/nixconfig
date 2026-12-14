# Local x86_64 package for Tiny Xbox 360 Backup Manager. packages.nix invokes
# this recipe to install the native executable and launcher assets from the
# upstream AppImage.
{
  appimageTools,
  autoPatchelfHook,
  dbus,
  fetchurl,
  fontconfig,
  lib,
  libglvnd,
  libx11,
  libxcursor,
  libxi,
  libxkbcommon,
  libxrender,
  makeWrapper,
  stdenv,
  wayland,
  xdg-utils,
}:

let
  pname = "tiny-xbox360-backup-manager";
  version = "0.18.0";
  appId = "fr.dechriste.TinyXbox360BackupManager";
  # Update the release version and content hash together. The application ID
  # names the desktop file that must also be present in the extracted release.
  src = fetchurl {
    url = "https://github.com/jeanmatthieud/TinyXbox360BackupManager/releases/download/v${version}/TinyXbox360BackupManager-v${version}-linux-x86_64.AppImage";
    hash = "sha256-A+44FMNs66d8RJtWioJWR6avu1FeRH0M56pTvLRz20U=";
  };
  appimageContents = appimageTools.extract { inherit pname version src; };
in
stdenv.mkDerivation {
  inherit pname version;
  # Extract the release once using AppImage tooling. The install phase below
  # copies files directly out of that extracted tree.
  src = appimageContents;
  dontUnpack = true;

  # Patch ELF dependencies for a native NixOS launch. runtimeDependencies
  # covers libraries such as the desktop/display integrations loaded at runtime.
  nativeBuildInputs = [ autoPatchelfHook makeWrapper ];
  buildInputs = [ fontconfig stdenv.cc.cc.lib ];
  runtimeDependencies = [
    dbus.lib
    libglvnd
    libx11
    libxcursor
    libxi
    libxkbcommon
    libxrender
    wayland
  ];

  # The picker reads the process's mount table. The FHS wrapper makes its
  # bind mounts show up as extra drives, pushing the dialog past its bounds.
  # Install the binary directly to keep the host view of mounted drives. Point
  # the desktop entry to that binary and publish the upstream icons alongside it.
  installPhase = ''
    runHook preInstall

    install -Dm755 "$src/usr/bin/TinyXbox360BackupManager" "$out/bin/${pname}"
    install -Dm644 "$src/usr/share/applications/${appId}.desktop" "$out/share/applications/${appId}.desktop"
    substituteInPlace "$out/share/applications/${appId}.desktop" \
      --replace-fail 'Exec=TinyXbox360BackupManager' 'Exec=${pname}'
    cp -r "$src/usr/share/icons" "$out/share/icons"

    runHook postInstall
  '';

  # Supply desktop helper executables such as xdg-open on the launcher PATH.
  postFixup = ''
    wrapProgram "$out/bin/${pname}" --prefix PATH : "${lib.makeBinPath [ xdg-utils ]}"
  '';

  meta = {
    description = "Xbox 360 game backup manager";
    homepage = "https://github.com/jeanmatthieud/TinyXbox360BackupManager";
    license = lib.licenses.gpl3Only;
    mainProgram = pname;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
