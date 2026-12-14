#!/bin/bash

# Prepare a blank NixOS target disk from the installer environment. Run as root
# from the repository root with -d <device-name> and -h <hostname>. The script
# replaces the partition table and filesystems and leaves the target mounted at
# /mnt for inspection and a separate nixos-install run. It needs the NixOS
# installer tools, parted, wipefs, blkid, dosfstools, and btrfs-progs.

# Check for root privileges
if [[ $EUID -ne 0 ]]; then
    echo "This script must be run as root" >&2
    exit 1
fi

# Parse block device and hostname parameters
while getopts "d:h:" opt; do
    case $opt in
        d) DEVICE="/dev/$OPTARG" ;;
        h) HOSTNAME="$OPTARG" ;;
        *) echo "Usage: $0 -d <block-device> -h <hostname> (e.g., -d sda -h myhost or -d nvme0n1 -h myhost)" >&2; exit 1 ;;
    esac
done

if [[ -z "$DEVICE" || "$DEVICE" == "/dev/" ]]; then
    echo "Error: Block device not specified. Use -d <device> (e.g., -d sda or -d nvme0n1)" >&2
    exit 1
fi

if [[ -z "$HOSTNAME" ]]; then
    echo "Error: Hostname not specified. Use -h <hostname>" >&2
    exit 1
fi

if [[ ! -b "$DEVICE" ]]; then
    echo "Error: $DEVICE is not a valid block device" >&2
    exit 1
fi

# Check if configuration.nix and system/static/ exist
if [[ ! -f "./configuration.nix" ]]; then
    echo "Error: ./configuration.nix not found in current directory" >&2
    exit 1
fi
if [[ ! -d "./system/static" ]]; then
    echo "Error: ./system/static/ not found in current directory" >&2
    exit 1
fi

# NVMe partition names insert p before the number. Other device names use the
# disk name followed directly by the number, as on /dev/sda.
if [[ "$DEVICE" =~ /dev/nvme[0-9]+n[0-9]+$ ]]; then
    PART_PREFIX="p"
else
    PART_PREFIX=""
fi

# Step 1. Release the known installer mount points in child-first order.
echo "Unmounting existing mounts under /mnt..."
for mount in /mnt/boot /mnt/home /mnt/nix /mnt; do
    if mountpoint -q "$mount"; then
        umount "$mount" || { echo "Error: Failed to unmount $mount" >&2; exit 1; }
    fi
done

# Step 2. Remove filesystem signatures from existing partitions 1 and 2 while
# their device nodes still exist. A detected signature aborts the workflow.
echo "Wiping filesystem signatures on partitions ${DEVICE}${PART_PREFIX}1 and ${DEVICE}${PART_PREFIX}2..."
sync
if [[ -b "${DEVICE}${PART_PREFIX}1" ]]; then
    wipefs -a "${DEVICE}${PART_PREFIX}1" || { echo "Error: Failed to wipe ${DEVICE}${PART_PREFIX}1" >&2; exit 1; }
fi
if [[ -b "${DEVICE}${PART_PREFIX}2" ]]; then
    wipefs -a "${DEVICE}${PART_PREFIX}2" || { echo "Error: Failed to wipe ${DEVICE}${PART_PREFIX}2" >&2; exit 1; }
fi
sync
if blkid "${DEVICE}${PART_PREFIX}1" | grep -q "TYPE" 2>/dev/null || blkid "${DEVICE}${PART_PREFIX}2" | grep -q "TYPE" 2>/dev/null; then
    echo "Error: Filesystem signatures still present on ${DEVICE}${PART_PREFIX}1 or ${DEVICE}${PART_PREFIX}2" >&2
    exit 1
fi

# Step 3. Clear signatures on the whole disk before creating the new GPT.
echo "Wiping filesystem signatures on $DEVICE..."
sync
wipefs -a "$DEVICE" || { echo "Error: Failed to wipe $DEVICE" >&2; exit 1; }
sync
if blkid "$DEVICE" | grep -q "TYPE"; then
    echo "Error: Filesystem signatures still present on $DEVICE" >&2
    exit 1
fi

# Step 4. Allocate a 2 GiB EFI System Partition and give the rest to Btrfs.
# Ask the kernel to rescan and confirm both partition nodes appeared.
echo "Partitioning $DEVICE..."
parted "$DEVICE" -- mklabel gpt
parted "$DEVICE" -- mkpart ESP fat32 1MiB 2049MiB
parted "$DEVICE" -- set 1 esp on
parted "$DEVICE" -- mkpart root btrfs 2049MiB 100%
partprobe "$DEVICE" || { echo "Error: Failed to update partition table" >&2; exit 1; }
sleep 2
if [[ ! -b "${DEVICE}${PART_PREFIX}1" || ! -b "${DEVICE}${PART_PREFIX}2" ]]; then
    echo "Error: Partitions ${DEVICE}${PART_PREFIX}1 or ${DEVICE}${PART_PREFIX}2 not found. Check lsblk:" >&2
    lsblk "$DEVICE"
    exit 1
fi

# Step 5. Format the ESP as FAT32 and create the Btrfs volume for the system.
echo "Formatting partitions..."
mkfs.fat -F 32 -n BOOT "${DEVICE}${PART_PREFIX}1" || { echo "Error: Failed to format ${DEVICE}${PART_PREFIX}1" >&2; lsblk "$DEVICE"; exit 1; }
mkfs.btrfs -f -L nixos "${DEVICE}${PART_PREFIX}2" || { echo "Error: Failed to format ${DEVICE}${PART_PREFIX}2" >&2; lsblk "$DEVICE"; exit 1; }

# Step 6. Read the filesystem UUIDs for stable mount definitions after reboot.
echo "Retrieving UUID for ${DEVICE}${PART_PREFIX}1 and ${DEVICE}${PART_PREFIX}2..."
BOOT_UUID=$(blkid -s UUID -o value "${DEVICE}${PART_PREFIX}1") || { echo "Error: Failed to retrieve UUID for ${DEVICE}${PART_PREFIX}1" >&2; exit 1; }
if [[ -z "$BOOT_UUID" ]]; then
    echo "Error: UUID not found for ${DEVICE}${PART_PREFIX}1" >&2
    exit 1
fi
echo "UUID for ${DEVICE}${PART_PREFIX}1: $BOOT_UUID"
UUID=$(blkid -s UUID -o value "${DEVICE}${PART_PREFIX}2") || { echo "Error: Failed to retrieve UUID for ${DEVICE}${PART_PREFIX}2" >&2; exit 1; }
if [[ -z "$UUID" ]]; then
    echo "Error: UUID not found for ${DEVICE}${PART_PREFIX}2" >&2
    exit 1
fi
echo "UUID for ${DEVICE}${PART_PREFIX}2: $UUID"

# Step 7. Mount the Btrfs top level temporarily to create the root, home, and
# Nix store subvolumes. Their separate mounts are established in the next step.
echo "Creating Btrfs subvolumes..."
mount "${DEVICE}${PART_PREFIX}2" /mnt || { echo "Error: Failed to mount ${DEVICE}${PART_PREFIX}2" >&2; exit 1; }
for subvol in @ @home @nix; do
    if btrfs subvolume list /mnt | grep -q "path $subvol$"; then
        btrfs subvolume delete "/mnt/$subvol" || { echo "Error: Failed to delete existing subvolume $subvol" >&2; umount /mnt; exit 1; }
    fi
done
btrfs subvolume create /mnt/@ || { echo "Error: Failed to create subvolume @" >&2; umount /mnt; exit 1; }
btrfs subvolume create /mnt/@home || { echo "Error: Failed to create subvolume @home" >&2; umount /mnt; exit 1; }
btrfs subvolume create /mnt/@nix || { echo "Error: Failed to create subvolume @nix" >&2; umount /mnt; exit 1; }
umount /mnt

# Step 8. Mount the layout that nixos-generate-config and nixos-install see.
# The Btrfs option string is mirrored in the generated partitions module.
echo "Mounting partitions..."
MOUNT_OPTS="compress=lzo,space_cache=v2,noatime,discard=async"
mount -o "$MOUNT_OPTS,subvol=@" "${DEVICE}${PART_PREFIX}2" /mnt || { echo "Error: Failed to mount ${DEVICE}${PART_PREFIX}2" >&2; exit 1; }
mkdir -p /mnt/{boot,home,nix}
mount "${DEVICE}${PART_PREFIX}1" /mnt/boot || { echo "Error: Failed to mount ${DEVICE}${PART_PREFIX}1" >&2; umount /mnt; exit 1; }
mount -o "$MOUNT_OPTS,subvol=@home" "${DEVICE}${PART_PREFIX}2" /mnt/home || { echo "Error: Failed to mount ${DEVICE}${PART_PREFIX}2 for /home" >&2; umount /mnt/boot /mnt; exit 1; }
mount -o "$MOUNT_OPTS,subvol=@nix" "${DEVICE}${PART_PREFIX}2" /mnt/nix || { echo "Error: Failed to mount ${DEVICE}${PART_PREFIX}2 for /nix" >&2; umount /mnt/boot /mnt/home /mnt; exit 1; }

# Step 9. Detect the target's hardware and mount layout under /mnt.
echo "Generating hardware configuration..."
nixos-generate-config --root /mnt

# Step 10. Write the host-local mount overrides into the source checkout.
# mkForce makes these installer-selected mounts win over detected defaults.
echo "Creating system/dynamic/partitions.nix..."
mkdir -p ./system/dynamic
cat << EOF > ./system/dynamic/partitions.nix
# Host-local filesystem layout generated by setup-nixos-configs.sh.
# Btrfs subvolumes share the root UUID. The EFI partition has its own UUID.
{ config, lib, pkgs, ... }:

{
  fileSystems."/" = lib.mkForce {
    device = "/dev/disk/by-uuid/$UUID";
    fsType = "btrfs";
    options = [ "subvol=@" "compress=lzo" "space_cache=v2" "noatime" "discard=async" ];
  };
  fileSystems."/home" = lib.mkForce {
    device = "/dev/disk/by-uuid/$UUID";
    fsType = "btrfs";
    options = [ "subvol=@home" "compress=lzo" "space_cache=v2" "noatime" "discard=async" ];
  };
  fileSystems."/nix" = lib.mkForce {
    device = "/dev/disk/by-uuid/$UUID";
    fsType = "btrfs";
    options = [ "subvol=@nix" "compress=lzo" "space_cache=v2" "noatime" "discard=async" ];
  };
  fileSystems."/boot" = lib.mkForce {
    device = "/dev/disk/by-uuid/$BOOT_UUID";
    fsType = "vfat";
  };
}
EOF

# Step 10.1. Persist the requested hostname so the matching host module applies.
echo "Creating system/dynamic/hostname.nix..."
cat << EOF > ./system/dynamic/hostname.nix
# Host-local identity generated by setup-nixos-configs.sh.
# The hostname selects any matching host policy imported by configuration.nix.
{ config, lib, pkgs, ... }:

{
  networking.hostName = "$HOSTNAME";
}
EOF

# Step 11. Copy the checkout and Git metadata into the installed system. This
# includes local files in the source tree, including a hardware configuration
# if one already exists there. Review the target hardware file before installing.
echo "Copying entire local directory (including .git) to /mnt/etc/nixos/..."
mkdir -p /mnt/etc/nixos
cp -r . /mnt/etc/nixos/ || { echo "Error: Failed to copy directory to /mnt/etc/nixos/" >&2; exit 1; }

# Step 12. Ensure the installed entry point imports the generated hostname.
echo "Adding import for ./system/dynamic/hostname.nix to configuration.nix..."
CONFIG_FILE="/mnt/etc/nixos/configuration.nix"
if ! grep -q "./system/dynamic/hostname.nix" "$CONFIG_FILE"; then
    sed -i '/\.\/system\/dynamic\/partitions.nix/a\    .\/system\/dynamic\/hostname.nix' "$CONFIG_FILE" || { echo "Error: Failed to add import to $CONFIG_FILE" >&2; exit 1; }
fi

# Check the installed entry point's syntax. NixOS evaluates its imports and
# option compatibility during the subsequent installation.
if [[ -f "$CONFIG_FILE" ]]; then
    if nix-instantiate --parse "$CONFIG_FILE" >/dev/null 2>&1; then
        echo "Configuration syntax is valid."
    else
        echo "Error: Invalid Nix syntax in $CONFIG_FILE. Ensure it includes ./hardware-configuration.nix and other imports." >&2
        exit 1
    fi
else
    echo "Error: $CONFIG_FILE not found after copying. Ensure ./configuration.nix exists." >&2
    exit 1
fi

echo "Setup complete. Verify $CONFIG_FILE and /mnt/etc/nixos/system/*, then run 'nixos-install'."
echo "After installation, reboot with 'reboot' (remove USB first)."
