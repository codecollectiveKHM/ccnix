{ lib, ... }:
{
  # ---------------------------------
  # Packages & apps only on this host
  # ---------------------------------

  myModules.apps =
    lib.genAttrs
      [
        "labguide" # desktop widget (list: modules/home/apps/labguide.nix)
        "pureref"
        "whisper" # whisper.cpp (CUDA) + transcribe/dictate
      ]
      (_: {
        enable = true;
      });

  # --------------------------------
  # Extra settings only on this host
  # --------------------------------

  wayland.windowManager.hyprland.extraConfig = ''
    hl.config({ input = { sensitivity = -1.0 } })
  '';

  programs.zsh.envExtra = ''
    export STARSHIP_HOST_ICON="*󰲢 "
  '';
}
