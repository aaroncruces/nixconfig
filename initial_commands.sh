# Historical installation and dotfiles command sequence. Run selected sections
# manually in the intended environment. The setup step erases its target disk,
# and the dotfiles reset removes the current user's ~/.config directory.

# Install basic tools into the current Nix profile before cloning the repo.
nix-env -iA nixos.tmux
nix-env -iA nixos.htop
nix-env -iA nixos.git
tmux

# Clone the configuration in the NixOS installer. The recorded setup command
# predates the script's required -h <hostname> argument. Supply the intended
# host name when preparing the selected disk and review /mnt/etc/nixos first.
git clone https://github.com/aaroncruces/nixconfig.git
cd nixconfig
bash setup-nixos-configs.sh -d nvme0n1
nixos-install

# Append a local snapshot of the Nix files. It can contain host-specific data
# and grows when run again. Git ignores dump.txt.
find . -type f -name "*.nix" -exec bash -c 'echo "{}"; cat "{}"; echo -e "\n"' \; >> dump.txt

# Clone the user's zsh plugin manager and Stow-managed dotfiles after booting.
mkdir -pv ~/gits
cd ~/gits
git clone https://github.com/mattmc3/antidote
git clone https://github.com/aaroncruces/dotfiles_stow
cd ~

# One-time dotfiles reset. Back up needed application settings first. This
# removes the user's entire ~/.config, including files Stow does not manage.
rm -rvf ~/.config

# Replace the repository-managed Stow links with the current common and desktop
# sets. Run this as the user whose home directory receives the links.
cd ~/gits/dotfiles_stow
git pull
bash stow_uninstall_desktop.sh
bash stow_uninstall_common.sh
bash stow_install_common.sh
bash stow_install_desktop.sh


# Update and activate the installed host configuration from a root shell.
sudo su

cd /etc/nixos
git pull
nixos-rebuild switch

# Windows recovery reference for restoring UEFI Windows boot files. These are
# Windows recovery shell commands. Formatting the selected ESP erases its
# boot files, so identify the correct disk and partition before using them.
# diskpart
# select disk 0  # Assuming /dev/sda
# list partition
# select partition <efi_part_number>  # e.g., partition 4
# format quick fs=fat32 label="EFI"
# assign letter=S
# exit

# bcdboot C:\Windows /s S: /f UEFI
