# Configure automatic login for the desktop account on the getty-managed
# console. The graphical display manager has its own autologin settings.
{ config, lib, pkgs, ... }:

{
  # Start a console session for this account without a password prompt.
  services.getty.autologinUser = "aaron";
}
