# Shared desktop font set. NixOS registers these packages with Fontconfig and
# exposes Font Manager for inspecting and selecting installed fonts.
{ config, lib, pkgs, ... }: {
  # The entry point configures access to unfree packages for all modules.
  # nixpkgs.config.allowUnfree = true;

  environment.systemPackages = with pkgs; [
    font-manager # GUI font selector and manager
  ];

  # Include document compatibility faces, symbol fonts, and a terminal font.
  fonts.packages = with pkgs; [
    arkpandora_ttf # free truetype font collection
    corefonts # microsoft core fonts (arial, times new roman, etc.)
    font-awesome # iconic font and css toolkit
    nerd-fonts.jetbrains-mono # jetbrains mono font with programming ligatures
    vista-fonts # microsoft vista fonts (calibri, consolas, etc.)
  ];
}
