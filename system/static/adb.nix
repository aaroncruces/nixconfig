# Install the Android SDK command-line tools, including adb and fastboot, in the
# shared system profile. Device-side debugging and authorization remain manual.
{ pkgs, ... }: {
  environment.systemPackages = [ pkgs.android-tools ];
}
