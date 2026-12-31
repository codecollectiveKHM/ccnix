# cc3 — lab workstation
{
  imports = [
    ./cc3-hardware.nix
    ./cc3-disko.nix
  ];
  system.stateVersion = "26.05";

  myModules.roles.lab.enable = true;
}
