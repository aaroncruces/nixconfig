# Shared keyboard layouts for X11 and virtual consoles, plus the host timezone.
# Other locale categories use the defaults selected elsewhere in NixOS.
{ config, lib, pkgs, ... }:

{
  services.xserver.xkb.layout = "es";
  console.keyMap = "es";
  time.timeZone = "America/Santiago"; # System clock display uses Chilean time rules.
}
