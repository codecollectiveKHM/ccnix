# ccnix

Code Collective lab NixOS fleet. Layout: [docs/TREE.md](docs/TREE.md) · Deploying: [docs/DEPLOY.md](docs/DEPLOY.md) · Students: [docs/STUDENTS.md](docs/STUDENTS.md) · Edge0: [docs/EDGE0.md](docs/EDGE0.md)

| Host | Notes |
|---|---|
| `cc1` | 5090, Ryzen 9 9950X, 186GB RAM, (NixOS/Ubuntu/Windows11) |
| `cc2` | 5090, Ryzen 9 9950X, 186GB RAM, (NixOS/Ubuntu/Windows11) |
| `cc3` | 3070, i7-7700K, 32GB RAM, (NixOS/Ubuntu/Windows10) |
| `cc4` | 3090Ti, i7-7700K, 32GB RAM, (NixOS/Ubuntu) |
| `cc5` | 2x4090, ?, ? (Ubuntu) |

## Daily use

Checkouts on every lab host: `~/.config/ccnix` (`flakeDir` in `flake.nix`) and `~/.config/nix-core`.

```sh
ns                 # rebuild this host (alias in nix-core's zsh.nix: tree update + git add -A + nixos-rebuild)
nstest             # same, against the local nix-core checkout (core main) instead of the locked core
nsd @workstation   # deploy from cc1: pull, build all, apply, nix-smoke; hosts that are off are skipped
nsd cc3,cc4 reboot # same, for a new NVIDIA driver or kernel: targets reboot into it
nix-smoke          # health check of this host (failed units, sshd, tailscale, GPU, ollama)
nix flake check    # format, deadnix, statix, gitleaks, Hyprland config, eval all hosts
nix fmt            # nixfmt-tree
```
**List what's on.** `nix eval .#nixosConfigurations.cc1.config.myModules --json | jq`

## Updates

Deploy from cc1 (cc2 is off most of the time): `nsd @workstation` pulls, builds every host on cc1, applies, runs `nix-smoke` on each and skips hosts that are off. When cc2 is back on: `nsd cc2` from cc2. Driver bumps, unreachable hosts and other snags: [docs/DEPLOY.md](docs/DEPLOY.md).

- **nix-core** follows `main`; `flake.lock` pins it, so the lab only moves when you bump it: `nsdlab bump` from a personal host. Core is edited from the personal hosts; here its checkout only pulls (`nstest` on cc1 tests core `main` against the lab).
- **Everything else** (`nix-claude-code`, ...): `update-flake-lock` opens a `flake.lock` PR every Monday and runs `check` on it; merge when green, then `nsd @workstation`.
Pinned by hand: pi 1.6.0 in nix-core's `pkgs/pi-coding-agent/default.nix` (`npm view @earendil-works/pi-coding-agent version`).
