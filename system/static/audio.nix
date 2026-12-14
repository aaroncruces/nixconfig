# Shared desktop sound stack. PipeWire serves ALSA and PulseAudio clients while
# WirePlumber manages devices, profiles, and routing.
{ config, lib, pkgs, ... }:

{
  # Enable PipeWire as the audio server
  services.pipewire = {
    enable = true;
    alsa.enable = true; # Enable ALSA support
    alsa.support32Bit = true; # Keep 32-bit applications and games able to use ALSA.
    pulse.enable = true; # Enable PulseAudio compatibility
    wireplumber.enable = true; # Enable WirePlumber session manager
  };

  # Install PulseMixer for audio control
  environment.systemPackages = with pkgs; [ pulsemixer ];

  # The compatibility service above owns the PulseAudio socket. Keep the
  # standalone daemon disabled so it does not compete for the same endpoint.
  # hardware.pulseaudio.enable = false; # Historical option name.
  services.pulseaudio.enable =
    false; # Disable PulseAudio server (using PipeWire-Pulse instead)
}
