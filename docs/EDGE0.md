# Edge0-145B on the lab GPUs

Edge0-145B (q3k) runs as `edge0.service` on **cc2** (port 8000) and **cc1** (port 8010: cc1's
JupyterHub holds 8000-8001): an OpenAI/Anthropic-compatible API on loopback, ~150 tok/s decode,
~4000 tok/s prefill on a 5090. It is **on demand** and **shared**: one server per host for
everyone, and **ollama on that host is stopped while it runs** (it comes back when edge0 stops).

Config: `modules/nixos/features/edge0.nix` in nix-core (server) · `myModules.ai.edge0Servers` in
`modules/nixos/base/site.nix` (clients: tunnels + pi providers).

| Server | API on the server | Tunnel port on clients | pi model |
|---|---|---|---|
| cc2 | `127.0.0.1:8000` | `18000` | Edge0 145B (cc2) |
| cc1 | `127.0.0.1:8010` | `18001` | Edge0 145B (cc1) |

The personal repo adds nixlab (`18002`); nixlab is the same machine as cc2, so only one of
them is ever up.

## 1. Use it on the server (any LAN machine or phone)

```sh
ssh alle@cc2.local          # or cc1.local · alle's password: ask the lab admin
edge0 status                # active = someone already started it
edge0 start                 # loads in 1-2 min, prints "ready"
pi                          # then /model → Edge0 145B
edge0 stop                  # when done, only if nobody else is using it
```

pi works on **that host's files** (the `alle` home there). Password SSH is LAN-only;
over Tailscale use a key.

## 2. Use a server's GPU with another machine's files (tunnel)

From a lab host (cc1, cc3, cc4, ...), for an agent working on repos that live there:

```sh
ssh alle@cc2.local edge0 start                  # or start it as in 1.
ssh -fN edge0-cc2                               # tunnel: local :18000 → cc2:8000 (cc1: edge0-cc1, :18001)
curl -s localhost:18000/v1/models               # check: lists edge0_145b
pi                                              # /model → Edge0 145B (cc2)
pkill -f 'ssh -fN edge0-cc2'                    # close the tunnel
```

Every ccnix host other than the server has the `edge0-<server>` ssh alias and pi provider.
Personal hosts with Orca keep these tunnels up permanently (`systemctl --user list-units
'edge0-tunnel-*'`): don't open a manual one there, the port is already taken.

Any other computer with Node.js 22.19+ (Linux, macOS, WSL): `edge0-connect.sh` (in nix-core's `static/scripts/`)
installs pi 1.6.0 into `~/.local` if missing, opens the tunnel to **cc1** or **cc2** (default), starts edge0 if idle and adds the
`edge0-<server>` provider to `~/.pi/agent/models.json` (backup kept):

```sh
curl -fsSLO https://raw.githubusercontent.com/Paramuno/nix-core/main/static/scripts/edge0-connect.sh
chmod +x edge0-connect.sh
./edge0-connect.sh up cc1    # alle's password once; then pi → /model → Edge0 145B (cc1)
./edge0-connect.sh down cc1  # close the tunnel (status | stop-server also available)
# both: up cc1 && up cc2 · .local not resolving: EDGE0_HOST=10.10.2.x ./edge0-connect.sh up cc1
```

Other clients: `ssh -fN -L 18000:localhost:8000 alle@cc2.local` (cc1: `-L 18001:localhost:8010 alle@cc1.local`),
then any OpenAI-compatible client at `http://localhost:18000/v1`, model `edge0_145b`, any API key.

## 3. Admin (on the server)

| Task | Command |
|---|---|
| Logs | `journalctl -u edge0 -f` |
| GPU | `nvidia-smi --query-gpu=memory.used,utilization.gpu --format=csv -l 2` |
| PLE table locked in RAM (~50 GB) | `grep VmLck /proc/$(pgrep -x strata)/status` |
| Speed of the last requests | `journalctl -u edge0 \| grep -o '{"time".*' \| jq -c '{in:.input_tokens,out:.generated_tokens,decode:.decode_tokens_per_second,prefill:.prefill_tokens_per_second}'` |
| Expert cache hit rate | `journalctl -u edge0 \| grep 'expert cache' \| tail` |

**Settings** (in `edge0.nix`): `ple-io=ram` (+8% prefill, needs `LimitMEMLOCK`),
`vramReserveMib` (default 3000: VRAM left for the desktop and request graphs).
Below ~100% cache hits on real work, try `vramReserveMib = 2000`.

**Update Edge0** (built by hand, not packaged; run inside `~/src/edge0`, direnv loads the
dev shell from `~/src/edge0-env`):

```sh
edge0 stop
cd ~/src/edge0 && git pull
cd edge0-strata && cmake --build build --target strata
cd ../edge0-infer && cmake --build --preset cpu --target edge0-infer
edge0 start
```

Model files: `~/models/Edge0-145B-q3k` (`hf download Edge0/Edge0-145B-q3k --local-dir ...`).
Check them with `build/cpu/bin/edge0-infer inspect --model ~/models/Edge0-145B-q3k`.

## 4. Troubleshooting

| Symptom | Cause / fix |
|---|---|
| `Permission denied` for alle | wrong password, or it differs on that host (NixOS sets it only at install): admin resets it with `sudo passwd alle` |
| Phone: no ping to 10.10.2.x | wifi client isolation or a separate wifi subnet: router setting |
| `edge0: command not found` | host not rebuilt: `nsd <host>` from the deploy host (docs/DEPLOY.md) |
| `edge0 failed` | `journalctl -u edge0 -n 30`; port busy (a manual `edge0-infer serve`?) or VRAM taken (cc1: ComfyUI) |
| `verify: instantiate: out of memory` | VRAM full: raise `vramReserveMib`, close GPU apps |
| pi can't find gemma on the server | edge0 is running, so ollama is stopped: `edge0 stop` |
| alle can't see `journalctl -u edge0` | by design (system logs); use `edge0 status` / ask admin |

## Notes

- Requests queue: several users work, but each waits for the others.
- `127.0.0.1` keeps the API off the network; every account on the server (incl. LAN `alle`
  sessions) can still use it. The service is sandboxed: home read-only, loopback-only
  network (`IPAddressDeny=any`), no new privileges.
- Edge0 was released 2026-11-12: treat it as untrusted code.
