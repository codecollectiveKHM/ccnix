# Lab login screen on X11: on Weston (nix-core desktop.nix) NVIDIA hosts show no mouse pointer.
# Sessions stay on Wayland. A HiDPI host sets services.xserver.dpi (96 = 100 %).
{
  config,
  lib,
  pkgs,
  ...
}:
let
  dpi = if config.services.xserver.dpi == null then 96 else config.services.xserver.dpi;
in
{
  config = lib.mkIf config.myModules.roles.lab.enable {
    services.displayManager.sddm = {
      wayland.enable = lib.mkForce false;
      settings.Theme.CursorSize = dpi / 4;
      # Without these: a 16 px pointer, and no scaling
      setupScript = ''
        printf '%s\n' 'Xcursor.theme: breeze_cursors' 'Xft.dpi: ${toString dpi}' |
          ${lib.getExe pkgs.xrdb} -nocpp -merge
      '';
    };
  };
}
