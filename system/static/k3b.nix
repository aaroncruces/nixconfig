# Install K3b and its disc-writing tools. The generated KDE configuration
# points K3b to known Nix store executables on every system deployment.
{ lib, pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    cdrdao
    cdrtools
    dvdplusrwtools
    kdePackages.k3b
    libdvdcss
    xorriso
  ];

  # Include the system profile and privileged wrapper directories in the K3b
  # search path. The KDE [$i] marker locks these entries against user overrides.
  # The per-program defaults resolve to the selected package versions.
  environment.etc."xdg/k3brc".text = lib.generators.toINI { } {
    "External Programs" = {
      "search path[$i]" = lib.concatStringsSep "," [
        "${pkgs.cdrdao}/bin"
        "${pkgs.cdrtools}/bin"
        "${pkgs.dvdplusrwtools}/bin"
        "/run/wrappers/bin"
        "/run/current-system/sw/bin"
      ];
      "cdrdao default[$i]" = "${pkgs.cdrdao}/bin/cdrdao";
      "cdrecord default[$i]" = "${pkgs.cdrtools}/bin/cdrecord";
      "dvd+rw-format default[$i]" = "${pkgs.dvdplusrwtools}/bin/dvd+rw-format";
      "growisofs default[$i]" = "${pkgs.dvdplusrwtools}/bin/growisofs";
      "mkisofs default[$i]" = "${pkgs.cdrtools}/bin/mkisofs";
      "readcd default[$i]" = "${pkgs.cdrtools}/bin/readcd";
    };
  };
}
