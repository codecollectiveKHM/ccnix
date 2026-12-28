# cc2 — lab workstation on a shared NVMe (old cc2 LUKS + Ubuntu): own ESP, GRUB menu
{ lib, pkgs, ... }:
{
  imports = [ ./cc2-hardware.nix ];
  system.stateVersion = "26.05";

  myModules.roles.workstation.enable = true;
  myModules.system = {
    nvidia.enable = true;
    ollama.enable = true;
    sharedSsh.enable = true; # dell, nixlab (personal tailnet) → admin@cc2:2222
    alle = {
      enable = true;
      lanSsh = true;
    };
    studentEnv.enable = true;
  };

  home-manager.users.alle =
    { pkgs, ... }:
    {
      programs.ags.enable = true;
      myModules.apps = lib.genAttrs [ "labguide" "pi" "yazi" ] (_: {
        enable = true;
      });
      home.packages = with pkgs; [
        figlet
        fastfetch
        kitty
      ];
    };

  boot.loader = {
    systemd-boot.enable = lib.mkForce false;
    timeout = 5;
    grub = {
      enable = true;
      device = "nodev";
      efiSupport = true;
      useOSProber = false;
      extraEntries = ''
        menuentry "Ubuntu" {
          insmod ext2
          search --no-floppy --fs-uuid --set=root fbd9a060-351b-446b-9121-9abc471b9bb0
          linux /boot/vmlinuz root=UUID=fbd9a060-351b-446b-9121-9abc471b9bb0 ro quiet splash
          initrd /boot/initrd.img
        }
        menuentry "Windows" {
          insmod part_gpt
          insmod fat
          search --no-floppy --fs-uuid --set=root 8206-8EAC
          chainloader /EFI/Microsoft/Boot/bootmgfw.efi
        }
      '';
    };
  };

  # Off whenever nixlab runs, so it pulls: daily, or at boot if that was missed. `boot`: the new
  # generation starts at the next reboot, never under a running session.
  system.autoUpgrade = {
    enable = true;
    flake = "github:codecollectiveKHM/ccnix";
    upgrade = false; # flake.lock decides, no channels
    operation = "boot";
  };

  myModules.system.edge0.enable = true; # systemctl start edge0 (any user)

  services.flatpak.enable = true; # Bottles (HM nix-flatpak)
  fonts.packages = [ pkgs.vista-fonts ]; # Calibri, Consolas, ...

  environment.systemPackages = [ pkgs.ollama ];
}
