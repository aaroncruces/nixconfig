# Install the Home Manager CLI into the shared system profile. Home Manager
# user configurations are managed separately from this module.
{ config, pkgs, lib, ... }:

{
  # Expose the CLI to users on each host that imports configuration.nix.
  environment.systemPackages = with pkgs; [ home-manager ];

}
