# Shared boot policy for the UEFI hosts. GRUB manages boot entries and the
# initrd loads Btrfs for the root layout created by the installer script.
{ config, lib, pkgs, ... }:

{
  boot = {
    supportedFilesystems = [ "btrfs" "ntfs" ];
    initrd.kernelModules = [ "btrfs" ];
    loader = {
      efi.canTouchEfiVariables = true;
      systemd-boot.enable = false;
      grub = {
        enable = true;
        efiSupport = true;
        # UEFI uses the mounted EFI System Partition. nodev avoids a legacy
        # disk boot-sector target, and os-prober discovers other systems.
        device = "nodev";
        useOSProber = true;
      };
    };
  };

  # Use a compressed in-memory swap device alongside any host-local disk swap.
  zramSwap.enable = true;
}
