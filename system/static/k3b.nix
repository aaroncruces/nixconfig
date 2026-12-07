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

  # K3b's default search directories do not include the NixOS system profile.
  # Manage only these paths; [$i] overrides stale paths saved in user settings.
  # Other K3b preferences remain editable.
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
