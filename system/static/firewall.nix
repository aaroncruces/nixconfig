# Shared NixOS firewall policy. Host modules can also declare interface and
# port rules, which only take effect when the NixOS firewall is enabled.
{ ... }:

{
  # Keep the host firewall disabled across rebuilds.
  networking.firewall.enable = false;

  # Retained rules for a configuration that enables the firewall. The host
  # modules define the actual SSH listener ports separately.
  networking.firewall.allowedTCPPorts = [ 1812 4662 ];
  networking.firewall.allowedUDPPorts = [ 4665 4672 ];
}
