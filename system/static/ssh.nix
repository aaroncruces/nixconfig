# Shared remote login policy. Base OpenSSH settings apply to both machines,
# while their host modules supply individual listener ports.
{ config, lib, pkgs, ... }:

{
  services.openssh = {
    enable = true;
    # Use public-key login, disallow direct root login, and keep forwarded X11
    # proxy listeners on loopback. Throttle concurrent unauthenticated clients.
    settings = {
      PermitRootLogin = "no";
      PubkeyAuthentication = true;
      PasswordAuthentication = false;
      PermitEmptyPasswords = false;
      X11Forwarding = true;
      X11UseLocalhost = true;
      MaxStartups = "10:30:100";
    };
  };
  # Preserve the entry point at /run/current-system/configuration.nix for
  # recovery if the original configuration.nix is lost.
  system.copySystemConfiguration = true;
}
