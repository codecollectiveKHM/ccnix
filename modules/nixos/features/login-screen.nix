# Lab login screen: SDDM's greeter runs on Weston (nix-core desktop.nix), which doesn't scale for
# the monitor and shows no pointer with NVIDIA's hardware cursor.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.displayManager.sddm;
  # Weston has no option for a software cursor, only a live toggle: Super+Shift+Space, then C
  weston = pkgs.weston.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      substituteInPlace libweston/backend-drm/drm.c --replace-fail \
        "device->kms_device = kms_device;" \
        "device->kms_device = kms_device; device->cursors_are_broken = true;"
    '';
  });
in
{
  config = lib.mkIf config.myModules.roles.lab.enable {
    services.displayManager.sddm.settings = {
      General.GreeterEnvironment = "QT_USE_PHYSICAL_DPI=1"; # scale to the monitor's real size
      Theme.CursorSize = 36; # doesn't scale with the rest
      Wayland.CompositorCommand =
        builtins.replaceStrings [ (lib.getExe pkgs.weston) ] [ (lib.getExe weston) ]
          cfg.wayland.compositorCommand;
    };
  };
}
