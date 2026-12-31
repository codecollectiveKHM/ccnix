{
  # --------------------------------
  # Extra settings only on this host
  # --------------------------------

  wayland.windowManager.hyprland.extraConfig = ''
    hl.config({
      input  = { sensitivity = -1.0 },
      cursor = { no_hardware_cursors = true },
    })
  '';

  programs.zsh.envExtra = ''
    export STARSHIP_HOST_ICON="*󰲦 "
  '';
}
