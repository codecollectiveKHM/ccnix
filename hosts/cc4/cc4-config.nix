# cc4 — lab workstation, RAVE
{
  imports = [ ./cc4-hardware.nix ];
  system.stateVersion = "26.05";

  myModules.roles.lab.enable = true;
  myModules.system = {
    ollama.enable = true;
    rave = {
      enable = true;
      torchSpec = ">=2.7";
      torchBackend = "cu128";
    };
  };

  home-manager.users.alle = {
    myModules.bundles.desktop.enable = true; # apps.hyprland → ~/.config/hypr
    myModules.apps.pi.enable = true;
    # Same as admin (cc4.nix); NVIDIA env comes from hardware/nvidia.nix
    wayland.windowManager.hyprland.extraConfig = ''
      hl.config({
        input  = { sensitivity = -1.0 },
        cursor = { no_hardware_cursors = true },
      })
    '';
  };

  # Early KMS (framebuffer console on the NVIDIA card)
  boot.kernelParams = [ "nvidia_drm.fbdev=1" ];
  boot.initrd.kernelModules = [
    "nvidia"
    "nvidia_modeset"
    "nvidia_uvm"
    "nvidia_drm"
  ];
}
