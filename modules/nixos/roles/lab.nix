# What every lab workstation has. Hosts add what differs, or override a default here.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (config.myModules.host) user;
  on = lib.mkDefault true;
in
{
  options.myModules.roles.lab.enable = lib.mkEnableOption "lab workstation role";

  config = lib.mkIf config.myModules.roles.lab.enable {
    myModules.roles.workstation.enable = on;
    myModules.system = {
      nvidia.enable = on;
      alle = {
        enable = on;
        lanSsh = on;
      };
      studentEnv.enable = on; # lab command, docs/STUDENTS.md
    };
    services.flatpak.enable = on; # Bottles (HM nix-flatpak)
    fonts.packages = [ pkgs.vista-fonts ]; # Calibri, Consolas, ...

    home-manager.users.${user} = {
      home.stateVersion = lib.mkDefault "25.05";
      myModules.bundles = {
        cli.enable = on;
        dev.enable = on;
        lab.enable = on; # gpg/pass, syncthing, AI clients, anydesk, languages
      };
      myModules.apps = {
        t3code.enable = on;
        pi.enable = on; # harness
      };
    };
  };
}
