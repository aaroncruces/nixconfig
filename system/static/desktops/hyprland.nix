# Shared Hyprland and XWayland configuration. desktop.nix imports this module
# for all hosts, so its packages and user units follow the deployed revision.
{ config, lib, pkgs, ... }:

let
  # Hyprland v0.55.2, pinned independently of the system nixpkgs channel.
  pinnedHyprland = builtins.getFlake "github:hyprwm/Hyprland/v0.55.2";

  # Select the compositor and matching portal build for the target platform.
  hyprlandPackages = pinnedHyprland.packages.${pkgs.stdenv.hostPlatform.system};
  hyprlandPortalPackage = hyprlandPackages.xdg-desktop-portal-hyprland;

  # X11 clients use /tmp/.X11-unix/X<n> for a local DISPLAY=:<n>. If that
  # entry disappears, the listening X<n>_ socket may still reach the same
  # server. This user-scoped helper restores the standard name in that case.
  # A stopped XWayland server or a missing backup socket requires recovery
  # through the graphical session itself.
  restoreXwaylandSocket = pkgs.writeShellApplication {
    name = "restore-hyprland-xwayland-socket";
    runtimeInputs = [ pkgs.coreutils pkgs.iproute2 ];
    text = ''
      for fallback in /tmp/.X11-unix/X[0-9]*_; do
        # Require the expected socket name and a display lock owned by this
        # user. Skip unrelated files and sockets belonging to other users.
        [[ -S $fallback && -O $fallback ]] || continue
        display=''${fallback##*/X}
        display=''${display%_}
        [[ $display =~ ^[0-9]+$ && -O /tmp/.X$display-lock ]] || continue

        socket=''${fallback%_}
        # Treat an existing entry, including a dangling symlink, as occupied.
        # A bound socket can exist before it accepts client connections, so
        # require the listening state explicitly.
        [[ ! -e $socket && ! -L $socket ]] || continue
        listener=$(ss --no-header --unix state listening "src $fallback")
        [[ -n $listener ]] || continue

        # A hard link gives clients the standard name for the same socket.
        # Without force, ln leaves any entry created concurrently intact.
        if ln -T -- "$fallback" "$socket"; then
          printf 'Restored XWayland socket %s\n' "$socket"
        fi
      done
    '';
  };
in
{
  # Publish Hyprland as a login session and enable X11 compatibility for apps
  # that still connect through XWayland, including Steam.
  programs.hyprland = {
    enable = true;
    xwayland.enable = true;
    package = hyprlandPackages.hyprland;
    portalPackage = hyprlandPortalPackage;
  };

  # Watch for changes such as a removed socket. The user default target also
  # covers display-manager sessions that leave graphical-session.target idle.
  # Inspect the watcher with systemctl --user status hyprland-xwayland-socket.path
  # and recovery output with journalctl --user -u hyprland-xwayland-socket.service.
  systemd.user.paths.hyprland-xwayland-socket = {
    description = "Watch for missing Hyprland XWayland sockets";
    wantedBy = [ "default.target" ];
    pathConfig.PathChanged = "/tmp/.X11-unix";
  };

  # Run a one-time check at user startup and after each path-unit activation.
  # Verify client connectivity with xrandr --listmonitors inside the session.
  systemd.user.services.hyprland-xwayland-socket = {
    description = "Restore a missing Hyprland XWayland socket";
    wantedBy = [ "default.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = lib.getExe restoreXwaylandSocket;
    };
  };

  # Install the Wayland tools, bar, launcher, cursor support, and polkit agent
  # used by the desktop. Keep the Hyprland portal version paired with Hyprland.
  environment.systemPackages = with pkgs; [
    wayland
    xwayland
    waybar
    hyprcursor
    libdrm
    mesa
    wayland-protocols
    hyprlandPortalPackage
    wlroots
    wofi
    hyprpolkitagent
    hyprls
  ];

  # Expose packaged Hyprland data under the system profile's share directory.
  environment.pathsToLink = [ "/share/hypr" ];
  
}
