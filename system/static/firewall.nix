{ ... }:

{
  # Keep the host firewall disabled across rebuilds.
  networking.firewall.enable = false;

  networking.firewall.allowedTCPPorts = [ 1812 4662 ];
  networking.firewall.allowedUDPPorts = [ 4665 4672 ];
}
