# Shared NVIDIA graphics stack and graphical login. This module connects the
# host driver, GDM/GNOME, and the container and media applications using CUDA.
{ config, pkgs, ... }:

# Historical example for pinning a patched NVIDIA source.
# let
#   nvidiaPatchSrc = builtins.fetchGit {
#     url = "https://github.com/icewind1991/nvidia-patch-nixos.git";
#     # Optional: rev = "your-commit-hash";  # Pin for reproducibility
#   };

# in 
{
  # nixpkgs.overlays = [ (import "${nvidiaPatchSrc}/overlay.nix") ];

  # nixpkgs.config.allowUnfree = true;

  # Export the Xorg configuration with NVIDIA selected as its video driver.
  services.xserver = {
    enable = true;
    videoDrivers = [ "nvidia" ];
    exportConfiguration = true;
    # displayManager.autoLogin.enable = true;
    # displayManager.autoLogin.user = "aaron";
  };
  # Offer GNOME and use GDM to start the selected graphical session.
  services.desktopManager.gnome.enable = true;
  services.displayManager.gdm.enable = true;

  hardware = {
    # Expose 64-bit and 32-bit graphics libraries to desktop clients and games.
    graphics = {
      enable = true;
      enable32Bit = true;
    };
    # Use the open NVIDIA kernel module with modesetting enabled. Keep both
    # optional NVIDIA power-management paths disabled in the current profile.
    nvidia = {
      modesetting.enable = true;
      powerManagement.enable = false;
      powerManagement.finegrained = false;
      nvidiaSettings = true;
      open = true; # Select false on systems requiring the proprietary kernel module.
      # package = pkgs.nvidia-patch.patch-nvenc (pkgs.nvidia-patch.patch-fbc
      #   config.boot.kernelPackages.nvidiaPackages.stable);
    };

    # NVIDIA Container Toolkit (CDI mode; no mounts needed)
    nvidia-container-toolkit = {
      enable = true;
      package = pkgs.nvidia-container-toolkit;
      # Removed mounts: Defaults handle nvidia-smi and devices
    };
  };

  # Register the NVIDIA Docker runtime alongside the CDI settings in vm.nix.
  virtualisation.docker = {
    enable = true;
    extraOptions =
      "--add-runtime nvidia=/run/current-system/sw/bin/nvidia-container-runtime";
  };

  # Build FFmpeg with CUDA filters and NVIDIA codecs. Install GPU monitoring
  # and CDI tools alongside it for troubleshooting host and container access.
  environment.systemPackages = with pkgs; [
    (ffmpeg-full.override {
      withUnfree = true;
      withNvenc = true;
      withNpp = true;
      withCuda = true;
      withNvdec = true;
      withX265 = true;
      withCuvid = true;
    })
    nvtopPackages.full
    gpustat
    nvidia-container-toolkit # For manual CDI tools
  ];

  # Grant the configured desktop account access to video devices and Docker.
  users.users.aaron.extraGroups = [ "video" "docker" ];
}
