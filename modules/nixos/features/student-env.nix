# Student projects with no system installs (docs/STUDENTS.md): `lab` sets up uv/pixi/node per
# folder via direnv, nix-ld + envfs let wheels and tutorial scripts run, podman + distrobox cover
# apt-only tutorials, VSCodium as the editor. alle is shared, so logins are wiped at boot and by
# `lab logout`.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.myModules.system.studentEnv;
  inherit (config.users.users.alle) home;
  # Logins one student leaves for the next (relative to alle's home, globs allowed). Firefox:
  # files only, its profile may be HM-managed. ~/.ssh stays: edge0 tunnels use alle's key.
  wipe = [
    ".gitconfig" # `git config --global` and `gh auth setup-git`; HM's is ~/.config/git/config
    ".git-credentials"
    ".config/gh"
    ".claude.json"
    ".claude/.credentials.json"
    ".pi/agent/auth.json"
    ".cache/huggingface/token"
    ".huggingface/token"
    ".config/google-chrome"
    ".config/chromium"
    ".mozilla/firefox/*/cookies.sqlite*"
    ".mozilla/firefox/*/logins*.json"
    ".mozilla/firefox/*/key4.db"
    ".mozilla/firefox/*/sessionstore*"
    ".mozilla/firefox/*/storage"
    ".config/VSCodium/User/globalStorage/state.vscdb*" # GitHub/Open VSX sign-ins without a keyring
    ".local/share/kwalletd" # Plasma keyring: VSCodium, Chrome and app tokens
    ".local/share/keyrings"
    ".bash_history"
    ".local/state/zsh-history/.zsh_history"
  ];
  lab = pkgs.writeShellApplication {
    name = "lab";
    runtimeInputs = with pkgs; [
      git
      gum
      direnv
      uv
      pixi
      micromamba
      distrobox
      procps
      findutils
    ];
    runtimeEnv = {
      LAB_USER = "alle"; # `lab logout` refuses anyone else
      LAB_WIPE = lib.concatStringsSep "\n" wipe;
    };
    text = builtins.readFile ../../../static/lab/lab.sh;
  };
  # `conda` for people who know it: micromamba, into the project's ./env that `cd` activates
  conda = pkgs.writeShellApplication {
    name = "conda";
    runtimeInputs = [ pkgs.micromamba ];
    text = ''
      case ''${1:-} in
        activate | deactivate | init)
          echo "conda $1: not needed, cd into the project folder activates its ./env (lab open)" >&2
          exit 0
          ;;
      esac
      exec micromamba "$@"
    '';
  };
in
{
  options.myModules.system.studentEnv.enable =
    lib.mkEnableOption "student project environments (`lab`)";

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = config.myModules.system.alle.enable;
        message = "studentEnv needs myModules.system.alle.enable";
      }
    ];

    # Prebuilt binaries: uv's Python, pip wheels (opencv, PyQt, sounddevice), conda packages
    programs.nix-ld = {
      enable = true;
      libraries = with pkgs; [
        glib
        libGL
        libxkbcommon
        fontconfig
        freetype
        dbus
        libx11
        libxext
        libxrender
        libxi
        libxrandr
        libxcursor
        libxfixes
        libxinerama
        libsm
        libice
        libxcb
        alsa-lib
        portaudio
        libsndfile
        ffmpeg
        libusb1
        expat
      ];
    };
    services.envfs.enable = true; # /bin/bash, /usr/bin/python3 in tutorial scripts resolve via PATH

    # `docker` and `docker compose` for tutorials, rootless; GPU: --device nvidia.com/gpu=all
    virtualisation.podman = {
      enable = true;
      dockerCompat = true;
      defaultNetwork.settings.dns_enabled = true;
    };
    hardware.nvidia-container-toolkit.enable = config.myModules.system.nvidia.enable;

    environment.systemPackages = with pkgs; [
      lab
      conda
      uv
      pixi
      micromamba
      nodejs
      distrobox
      podman-compose
    ];

    # Boot only (!): the resetup run on every switch would sign out students mid-session
    systemd.tmpfiles.rules = map (p: "R! ${home}/${p}") wipe;

    home-manager.users.alle = {
      programs.bash.enable = true; # direnv's hook; alle's default shell
      programs.direnv = {
        enable = true;
        nix-direnv.enable = true;
        silent = true;
      };
      # FHS: extensions' prebuilt language servers and debuggers run unpatched. Extensions stay
      # writable (Open VSX); direnv makes the editor see the project's .venv/pixi/env.
      programs.vscodium = {
        enable = true;
        package = pkgs.vscodium.fhs;
        profiles.default.extensions = with pkgs.vscode-extensions; [
          ms-python.python
          ms-python.debugpy
          detachhead.basedpyright # Pylance isn't on Open VSX
          ms-toolsai.jupyter
          mkhl.direnv
        ];
      };
      # HTTPS credentials in memory for 1 h, never on disk
      programs.git = {
        enable = true;
        settings.credential.helper = "cache --timeout=3600";
      };
    };
  };
}
