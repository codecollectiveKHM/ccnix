# SSH public keys: one source for authorized_keys (modules/nixos/base/users.nix)
# and agenix recipients (secrets/secrets.nix).
rec {
  users = {
    cc1 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIP9zHr4+PtAx3W18a/g96OarrbxPlh3r+4RpWLYPCWFI admin@cc1";
    cc2 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICZjlV5gu2Nzn8AvNJjdLRLEIx6egXDNiHZZTjJyNbl/ admin@cc2";
    dell = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIObc0G/3xu6Y2sqT7peA3gJsaHEyn+Wz616kRZtNMhQV dell";
    nixlab = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAII6AYDTa32C/aMst179f7tGaV+7ainNvxbFlm3S3ziMM cc2";
    graphene = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJO0CBNWUxWPJguzM7MgmQu9TsCT4kJN3lRQZXE6GNQ2 graphene";
  };
  # Devices allowed to log in as the primary user (and root) on every host
  admins = [
    users.cc1 # nsd deploys from cc1 (cc2 when it's on)
    users.cc2
  ];

  # Shared-in devices: primary user only, on hosts with myModules.system.sharedSsh
  shared = [
    users.dell
    users.nixlab
    users.graphene
  ];

  # `cat /etc/ssh/ssh_host_ed25519_key.pub` on each host (agenix recipients)
  hosts = { };
}
