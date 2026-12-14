# Configure the shared desktop account, its login shell, and access to local
# administration, devices, containers, VMs, and packet capture.
{ config, lib, pkgs, ... }:

{
  # Membership in this group provides access to the capture integration in
  # system/static/wireshark.nix.
  users.groups.wireshark = {
    members = [ "aaron" ];
  };
  users.users.aaron = {
    isNormalUser = true;
    # Supplementary groups grant administrative and service/device access.
    # Review memberships alongside the modules that configure those services.
    extraGroups = [
      "wheel"
      "networkmanager"
      "input" # For Waybar to access input devices
      "audio" # For audio device access
      "video" # For video device access (e.g., GPU, webcam)
      "networkmanager" # For managing network connections
      "docker" # Optional: for Docker, if used
      "libvirtd" # Optional: for virtual machines, if used
      "kvm"
      "vboxusers" # For VirtualBox access
      "plugdev"
      "gamemode"
      "uinput"
      "wireshark"
      "cdrom"
      "optical"
      # for usb serial. change it to other file
      "dialout"
    ];
    # Bootstrap password for a newly created account. Replace after install.
    initialPassword = "changeme";
    shell = pkgs.zsh;
  };

  # Enable zsh for proper shell integration
  programs.zsh.enable = true;

  # Expose zsh in the system profile as well as selecting it as the login shell.
  environment.systemPackages = with pkgs; [ zsh ];
  # Limit Nix daemon access to members of the administrative wheel group.
  nix.settings.allowed-users = [ "@wheel" ];
}
