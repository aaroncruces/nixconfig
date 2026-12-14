# Host policy for whitetower. The hostname guard scopes its Windows volume,
# GPU passthrough, libvirt, SSHFS automount, and wired bridge to this machine.
{ config, lib, pkgs, ... }:

let
  # Import the same reusable bridge/address-cascade builder used by nixdev.
  networkmanagerBridgeAddressCascade =
    import ../lib/networkmanager-bridge-address-cascade.nix {
      inherit lib pkgs;
    };

  # Build whitetower's NetworkManager bridge configuration. DHCP is tried first;
  # once the DHCP server identifies the LAN, the dispatcher swaps in the stable
  # preferred address for known networks.
  whitetowerBridgeAddressCascade =
    networkmanagerBridgeAddressCascade.mkBridgeDhcpAddressCascade {
      # Name of the Linux bridge interface exposed to the rest of the system.
      bridgeInterface = "br0";

      # Physical NIC that NetworkManager enslaves into the bridge.
      ethernetInterface = "enp4s0";

      # Declarative NetworkManager profile ID for the normal DHCP bridge.
      dhcpProfileId = "bridge-br0";

      # Declarative NetworkManager profile ID for the no-DHCP fallback bridge.
      noDhcpFallbackProfileId = "bridge-br0-static-fallback";

      # Static IPv4 address used when the fallback profile is activated.
      noDhcpFallbackAddress = "192.168.1.12";

      # Preferred stable host addresses for LANs identified by their DHCP server.
      # Unknown DHCP servers keep the ordinary DHCP lease.
      dhcpServerAddressRules = [
        {
          # 192.168.0.x LAN.
          dhcpServerAddress = "192.168.0.1";
          preferredHostAddress = "192.168.0.12";
        }
        {
          # 192.168.1.x LAN.
          dhcpServerAddress = "192.168.1.1";
          preferredHostAddress = "192.168.1.12";
        }
        {
          # 192.168.2.x LAN.
          dhcpServerAddress = "192.168.2.1";
          preferredHostAddress = "192.168.2.12";
        }
      ];
    };
in {
  # Keep device IDs, remote mounts, and listener settings local to whitetower.
  config = lib.mkIf (config.networking.hostName == "whitetower") {
    # Optional Windows data mount. Ownership and masks expose it to the
    # desktop account, and a missing partition does not block boot.
    fileSystems."/winfs" = lib.mkForce {
      device = "/dev/disk/by-uuid/3E28357F283536ED";
      fsType = "ntfs";
      options = [
        "defaults"
        "nofail"
        "uid=1000"
        "gid=100"
        "dmask=022"
        "fmask=133"
      ]; # User-readable, aaron access
    };

    # Reference mount for the Windows EFI partition.
    # fileSystems."/winefi" = lib.mkForce {
    #   device = "/dev/disk/by-uuid/EAB0-361A";
    #   fsType = "vfat";
    #   options = [ "defaults" "nofail" ]; # User-readable, aaron access
    # };

    # FUSE kernel support is required by the host's SSHFS mounts.
    boot.kernelModules = [ "fuse" ];

    # Enable the AMD IOMMU and reserve the selected GPU for vfio-pci. Load
    # VFIO from the initrd and keep the normal AMD GPU drivers away from it.
    boot.kernelParams =
      [ "amd_iommu=on" "iommu=pt" "vfio-pci.ids=1002:15dd,1002:15de" ];

    boot.initrd.kernelModules = [ "vfio_pci" "vfio" "vfio_iommu_type1" ];

    boot.blacklistedKernelModules = [ "amdgpu" "radeon" ];

    boot.extraModprobeConfig = ''
      options vfio-pci ids=1002:15dd,1002:15de
      softdep amdgpu pre: vfio-pci
    '';

    # Enable the libvirt daemon and its desktop management application here.
    virtualisation.libvirtd.enable = true;
    programs.virt-manager.enable = true;

    # Allow FUSE mounts that are usable by accounts other than their owner.
    programs.fuse.userAllowOther = true;

    # Install SSHFS
    environment.systemPackages = with pkgs; [ fuse3 sshfs sshfs-fuse ];

    # Reference for a static Windows chainloader entry. Shared GRUB policy
    # currently uses OS probing to discover other installed systems.
    # boot.loader.grub.extraEntries = ''
    #   menuentry "Windows" {
    #     insmod part_gpt
    #     insmod fat
    #     insmod chain
    #     search --no-floppy --fs-uuid --set=root EAB0-361A
    #     chainloader /EFI/Microsoft/Boot/bootmgfw.efi
    #   }
    # '';

    # Select this host's listener port while retaining the shared SSH policy.
    services.openssh.ports = [ 1812 ];

    # Enable SSHFS support
    boot.supportedFilesystems = [ "sshfs" ];

    # Mount the redtower export when accessed. SSHFS uses the configured SSH
    # identity and port and attempts to reconnect after a dropped connection.
    # Treat the mount as optional at boot so it can stay offline on other LANs.
    #
    # For option changes, close files and leave /redtower in all shells.
    # Stop both units before switching to prevent access triggering a mount.
    #   sudo systemctl stop redtower.automount redtower.mount
    #   sudo nixos-rebuild switch
    #   sudo systemctl start redtower.automount
    # If switched while mounted, SSHFS rejects systemd's "-o remount".
    # If journalctl -b -u redtower.mount confirms that error and /etc/fstab
    # has the new options, run sudo systemctl restart redtower.mount once.
    # Verify access with ls /redtower and findmnt -t fuse.sshfs -M /redtower.
    fileSystems."/redtower" = {
      device = "aaron@192.168.0.10:/";
      fsType = "sshfs";
      options = [
        "allow_other"
        "default_permissions"
        "reconnect"
        "port=1810"
        "IdentityFile=/home/aaron/.ssh/id_ed25519_nopass"

        # Root cannot answer an SSH prompt during automount. Ignore both
        # known_hosts files for this mount only and discard new host keys.
        # This accepts an impostor at the configured address. To restore
        # verification, remove these three options, verify the host key as
        # root for this address and port, then follow the steps above.
        "StrictHostKeyChecking=no"
        "UserKnownHostsFile=/dev/null"
        "GlobalKnownHostsFile=/dev/null"

        "_netdev"
        "x-systemd.automount"
        "noauto"
        "nofail"
      ];
    };

    # Enable NetworkManager as the only network configuration manager.
    networking.networkmanager.enable = true;

    # Disable NixOS' legacy DHCP path so it does not race NetworkManager.
    networking.useDHCP = false;

    # Prevent the physical NIC from being configured directly; it is a bridge
    # slave and gets connectivity through br0.
    networking.interfaces.enp4s0.useDHCP = false;

    # Keep the unmanaged list empty so NetworkManager can own br0 and enp4s0.
    networking.networkmanager.unmanaged = [ ];

    # Do not block boot on wired network detection or DHCP timeouts.
    systemd.services."NetworkManager-wait-online".enable = false;

    # Install the generated dispatcher hook into
    # /etc/NetworkManager/dispatcher.d. It runs after DHCP events on br0.
    networking.networkmanager.dispatcherScripts =
      [ whitetowerBridgeAddressCascade.dispatcherScript ];

    # Generated bridge, no-DHCP fallback, and bridge-slave profiles.
    networking.networkmanager.ensureProfiles.profiles =
      whitetowerBridgeAddressCascade.profiles;

  };
}
