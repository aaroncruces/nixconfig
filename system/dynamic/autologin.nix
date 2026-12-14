# Shared graphical login policy imported by configuration.nix. The display
# manager starts Hyprland automatically for the configured desktop user.
{ config, lib, pkgs, ... }:

{
  services.displayManager = {
    # This bypasses the graphical password prompt at startup. The console
    # login policy is configured independently in user/services.nix.
    autoLogin = {
      enable = true;
      user = "aaron";
    };
    defaultSession = "hyprland";
  };
}
