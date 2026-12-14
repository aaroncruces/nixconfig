# System entry point for both host branches. Shared modules supply defaults and
# the local files created at installation identify the machine and its disks.
{ config, lib, pkgs, ... }:

{
  imports = [
    # NixOS installer output for this machine's detected hardware.
    ./hardware-configuration.nix

    # Shared desktop, boot, device access, network services, and applications.
    ./system/static/locale.nix
    ./system/static/desktop.nix
    
    ./system/static/ssh.nix
    ./system/static/firewall.nix
    ./system/static/bootloader.nix
    ./system/static/audio.nix
    ./system/static/adb.nix
    ./system/static/pspdevel.nix
    ./system/static/dotnet.nix
    ./system/static/fonts.nix
    ./system/static/vm.nix
    ./system/static/wireshark.nix
    ./system/static/packages.nix
    ./system/static/k3b.nix
    ./system/static/steam_udev.nix
    
    # Graphical login policy shared by the configured hosts.
    ./system/dynamic/autologin.nix

    ./system/static/bluetooth.nix

    # NVIDIA graphics and local files generated for this installation.
    ./system/static/nvidia.nix
    ./system/dynamic/partitions.nix
    ./system/dynamic/hostname.nix

    # Each module applies only when networking.hostName matches that host.
    ./system/dynamic/whitetower.nix
    ./system/dynamic/nixdev.nix

    # Shared accounts, console login, and user-facing management tools.
    ./user/users.nix
    ./user/services.nix
    ./user/homemanager.nix
  ];
  # Several shared packages require unfree licensing. Flakes resolve the pinned
  # Hyprland source independently of the system's Nixpkgs channel.
  nixpkgs.config.allowUnfree = true;
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # This value preserves stateful module defaults chosen at installation.
  # Review any migration requirements before changing it on an installed host.
  # system.stateVersion = "25.05"; # Older value retained for reference.
  system.stateVersion = "25.11";
}
