# Shared PSP development, emulator, and USB access support. The tool list
# provides host-side build dependencies, PPSSPP, and Gamescope.
{ config, lib, pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    git
    gnumake
    gcc
    pkg-config
    libusb1
    libusb-compat-0_1
    readline
    ncurses
    ppsspp
    gamescope
  ];

  # Match the configured Sony USB vendor/product pair. uaccess adds a seat
  # ACL, and mode 0666 grants read/write access beyond that ACL.
  services.udev.extraRules = ''
    SUBSYSTEM=="usb", ATTR{idVendor}=="054c", ATTR{idProduct}=="01c9", TAG+="uaccess", MODE="0666"
  '';
}
