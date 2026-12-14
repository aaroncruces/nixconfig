# Import the graphical sessions offered by the shared configuration and select
# how user SSH agents and GNOME keyring integration are handled system-wide.
{ config, lib, pkgs, ... }:

{
  imports = [ ./desktops/i3.nix ./desktops/hyprland.nix ./desktops/gnome.nix ];

  # Disable these built-in keyring and SSH agent startup paths for all sessions.
  services.gnome.gnome-keyring.enable = false;
  services.gnome.gcr-ssh-agent.enable = false;
  programs.ssh.startAgent = false;
  
}
