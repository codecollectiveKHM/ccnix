# cc1 — lab workstation: ComfyUI, JupyterHub, RAVE
{ pkgs, ... }:
{
  imports = [
    ./cc1-hardware.nix
    ./cc1-disko.nix
  ];
  system.stateVersion = "26.05";

  myModules.roles.workstation.enable = true;
  myModules.system = {
    nvidia.enable = true;
    ollama.enable = true;
    sharedSsh.enable = true; # dell, nixlab (personal tailnet) → admin@cc1:2222
    edge0 = {
      enable = true; # docs/EDGE0.md
      port = 8010; # JupyterHub holds 8000 (hub) and 8001 (proxy API)
    };
    comfyui = {
      enable = true;
      tailscaleServe = true;
    };
    jupyterhub.enable = true;
    rave = {
      enable = true;
      torchSpec = ">=2.7";
      torchBackend = "cu128";
    };
    alle = {
      enable = true;
      shell = pkgs.zsh;
      lanSsh = true;
    };
    studentEnv.enable = true; # lab command, docs/STUDENTS.md
  };

  # alle: full CLI + desktop package set, only these app configs
  home-manager.users.alle =
    { lib, ... }:
    {
      programs.ags.enable = true;
      myModules.bundles = {
        cli.enable = true;
        desktop.enable = true;
        dev.enable = true;
        lab.enable = true;
      };
      myModules.apps = lib.mkMerge [
        (lib.genAttrs [ "labguide" "pi" "t3code" ] (_: {
          enable = true;
        }))
        # Apps alle opts out of from the bundles (keeps fzf git kitty lazygit ssh starship zsh)
        (lib.genAttrs
          [
            "eza"
            "fastfetch"
            "yazi"
            "zellij"
            "ags"
            "dunst"
            "firefox"
            "hyprland"
            "mpv"
            "rofi"
            "swayimg"
            "vlc"
            "waybar"
            "wlr-which-key"
            "zathura"
            "gh-dash"
            "miniconda"
            "quarto"
            "rust"
            "gpg"
            "syncthing"
          ]
          (_: {
            enable = false;
          })
        )
      ];
    };

  # CUDA for unpatched binaries; the common libraries: features/student-env.nix
  programs.nix-ld.libraries = with pkgs; [
    cudaPackages.cudatoolkit
    cudaPackages.cudnn
  ];

  services.flatpak.enable = true; # Bottles (HM nix-flatpak)
  fonts.packages = [ pkgs.vista-fonts ]; # Calibri, Consolas, ...

  environment.systemPackages = with pkgs; [
    ollama
    google-chrome
    vlc
    libreoffice
    blender
    reaper
    davinci-resolve
    arduino
    processing
    puredata
    audacity
    bitwig-studio
    supercollider-with-sc3-plugins
  ];
}
