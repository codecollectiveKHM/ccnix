# Deploying the lab

Normal path: `nsd @workstation` on cc1 (or cc2 when it's on). It pulls this repo and the
nix-core checkout, skips hosts that don't answer SSH, runs `nix-smoke` here, builds every target
here before touching any, applies, then runs `nix-smoke` on each target. Commit first: colmena
can't read a dirty tree.

| Host | Reachable from | Notes |
|---|---|---|
| cc1 | lab tailnet; dell/nixlab via `ssh cc1` (:2222, admin) | Deploy host. `nsdlab` from a personal host runs `nsd @workstation` here |
| cc2 | lab tailnet; dell via `ssh cc2` | Same machine as nixlab: off whenever nixlab runs. Catch up with `nsd cc2` on cc2 |
| cc3, cc4 | lab tailnet only | Slow first boots (i7): see "never detected" below |

## When the normal path isn't enough

| Situation | What to do |
|---|---|
| Release with a new NVIDIA driver or kernel | `nsd <hosts> reboot`: remotes boot into it and are waited for; the deploy host only gets it as boot default ("reboot here"). Until a reboot, the `nvidia` smoke check and `nvidia-container-toolkit-cdi-generator` fail with *Driver/library version mismatch* |
| colmena never detects a host after `--reboot` | Slow first boot, the deploy itself is done: `colmena exec -v --on <h> -- 'readlink /run/current-system; nix-smoke'` |
| `colmena exec` prints nothing | It only shows output on failure: add `-v` |
| A `login.tailscale.com/a/...` link instead of a shell | The tailnet's SSH rule is in *check* mode. Open the link, or set it to *accept* for root from cc1/cc2 (tailnet access controls) |
| Host off for months: `root@...: Permission denied` | Its config predates the current admin keys. Once, from the deploy host: `ssh -t admin@<h>.tail92efad.ts.net "sudo install -d -m 700 /root/.ssh && echo '$(cat ~/.ssh/id_ed25519.pub)' \| sudo tee -a /root/.ssh/authorized_keys"`, then `nsd <h> reboot`, then `colmena exec --on <h> -- rm /root/.ssh/authorized_keys` |
| `hash mismatch in fixed-output derivation` | Upstream re-published a file under the same URL (AnyDesk, NDI). Override the hash where the package is used, with a "drop once nixpkgs has it" comment; check nixpkgs on the next core bump |
| JupyterHub: *Found database schema version ... != ...* | After a JupyterHub major bump. On cc1: `systemctl stop jupyterhub`, back up `/var/lib/jupyterhub/jupyterhub.sqlite`, then from that directory run `upgrade-db` with JupyterHub's own environment first on `PATH`/`PYTHONPATH` (plain `alembic` can't import jupyterhub), then `systemctl reset-failed jupyterhub && systemctl start jupyterhub` |
| *Home Manager 26.11 and Nixpkgs 27.05* warning | Harmless until Home Manager's release catches up with nixpkgs |
| A smoke check fails right after deploy | Its output names the unit: `journalctl -b -u <unit>`. Undo the host: `colmena exec --on <h> -- nixos-rebuild switch --rollback` |
