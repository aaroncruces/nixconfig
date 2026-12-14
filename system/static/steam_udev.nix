# Shared hardware access for Steam Input and supported controllers. The Steam
# hardware module supplies upstream rules and this file adds 8BitDo matches.
{ config, lib, pkgs, ... }: {

  # Match hidraw nodes by USB vendor ID or a matching parent-device name.
  # The rules add seat-access tags and set permissive device-node permissions.
  services.udev.extraRules = ''
    KERNEL=="hidraw*", ATTRS{idVendor}=="2dc8", MODE="0666", TAG+="uaccess", TAG+="udev-acl"
    KERNEL=="hidraw*", KERNELS=="*2DC8:*", MODE="0666", TAG+="uaccess", TAG+="udev-acl"
  '';
  hardware.steam-hardware.enable = true;
  # Add the desktop account to the system input group as an additional path.
  users.users.aaron.extraGroups = [ "input" ];
}
