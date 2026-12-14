# Shared Docker storage and QEMU bridge policy. Individual host modules can
# enable libvirt and configure devices or networks for that machine.
{ config, lib, pkgs, ... }:

{
  # Inspect the firmware paths advertised for a particular libvirt machine
  # type when checking firmware changes after a QEMU update.
  # virsh domcapabilities --machine pc-q35-9.2 | xmllint --xpath '/domainCapabilities/os' -

  environment.systemPackages = with pkgs; [
    # Virtualization
    # virt-manager # GUI for managing virtual machines
    # swtpm # Software TPM emulator
    # dnsmasq # Lightweight DNS forwarder and DHCP server
    # virtio-win # VirtIO drivers for Windows guests
    # win-spice # SPICE client for Windows
    # virglrenderer # Virtual GPU renderer for QEMU
    cdrtools # CD/DVD/Blu-ray creation tools
  ];

  virtualisation = {
    # Use Btrfs for Docker storage and accept CDI device definitions. The
    # NVIDIA runtime is added separately in nvidia.nix.
    docker = {
      enable = true;
      storageDriver = "btrfs";
      daemon.settings = {
        features = {
          cdi = true; # Enables Container Device Interface for GPU passthrough
        };
      };
    };
    # Reference configurations for optional VirtualBox and libvirt features.
    # virtualbox.host = {
    #   enable = true;
    #   enableExtensionPack =
    #     true; # enables oracle extension pack for usb support
    #   enableKvm = true;
    #   addNetworkInterface =
    #     false; # modprobe disable kvm if needed to use not/nat network
    # };
    # libvirtd = {
    #   enable = true;
    #   qemu = {
    #     vhostUserPackages = with pkgs; [ virtiofsd ];
    #     swtpm.enable = true;
    #     ovmf.enable = true;
    #     ovmf.packages = [ pkgs.OVMFFull.fd ];
    #     # ovmf.packages = [ (pkgs.OVMFFull.override { secureBoot = true; tpmSupport = true; }).fd ];
    #   };
    # };
    # spiceUSBRedirection.enable = true; # enable usb redirection in virt-manager
  };

  # Reference settings for VM management and host account access.
  # programs.virt-manager.enable = true;
  # users.extraGroups.vboxusers.members = [ "user-with-access-to-virtualbox" ];
  # users.extraGroups.libvirtd.members = [ "user-with-access-to-virtualbox" ];

  # Reference activation hook to stage the Windows VirtIO driver ISO.
  # system.activationScripts.createVirtioIso = lib.stringAfter [ "var" ] ''
  #   mkdir -p /var/lib/libvirt/images
  #   if [ ! -f /var/lib/libvirt/images/virtio-win.iso ]; then
  #     ${pkgs.cdrtools}/bin/mkisofs -o /var/lib/libvirt/images/virtio-win.iso -J -R ${pkgs.virtio-win}
  #     chown root:kvm /var/lib/libvirt/images/virtio-win.iso
  #     chmod 644 /var/lib/libvirt/images/virtio-win.iso
  #   fi
  # '';

  # Allow QEMU's bridge helper to attach guests to the host bridge or libvirt's
  # conventional virtual bridge when those interfaces are present.
  environment.etc."qemu/bridge.conf" = {
    text = ''
      allow br0
      allow virbr0
    '';
  };
}
