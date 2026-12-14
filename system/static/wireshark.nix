# Shared Wireshark package and capture integration. The users module assigns
# the desktop account to the Wireshark capture group.
{ config, lib, pkgs, ... }: {

  environment.systemPackages = with pkgs; [
    wireshark # Packet analyzer
  ];

  # Enable the NixOS capture setup and use the same package as the system CLI.
  programs.wireshark = {
    enable = true;
    package =
      pkgs.wireshark;
  };

}
