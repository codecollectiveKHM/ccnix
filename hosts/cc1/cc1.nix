{
  # ---------------------------------
  # Packages & apps only on this host
  # ---------------------------------

  myModules.apps.labguide.enable = true; # desktop widget (list: modules/home/apps/labguide.nix)

  # --------------------------------
  # Extra settings only on this host
  # --------------------------------

  wayland.windowManager.hyprland.extraConfig = ''
    hl.config({ input = { sensitivity = -1.0 } })
  '';

  programs.zsh.envExtra = ''
    export STARSHIP_HOST_ICON="*󰲠 "
  '';
}
