# Optional manual Xorg startup through xinit or startx. The shared desktop
# module does not import this file. A manual session uses the Stow-managed
# .xinitrc and an unused display/VT in place of a display-manager session.
{ config, lib, pkgs, ... }:

{
  # Supply the window manager, session launcher, display tools, and X authority
  # utility for the user-provided .xinitrc.
  environment.systemPackages = with pkgs; [
    i3
    polybar
    dmenu
    picom
    xorg.xorgserver
    xorg.xinit
    xorg.xf86inputlibinput
    xorg.xrandr
    xorg.xset
    xorg.xsetroot
    xorg.xauth
  ];
  # Generate and export an Xorg configuration using the modesetting driver.
  # User session configuration and .xinitrc are maintained through Git and Stow.
  services.xserver = {
       enable = true;
      #  windowManager.i3 = {
      #    enable = true;
      #    package = pkgs.i3;
      #  };
       videoDrivers = [ "modesetting" ]; # Let NixOS auto-detect the driver
       exportConfiguration = true; # Optional: Ensures X config files are generated
  };
}
