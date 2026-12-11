# Soloist in rootless podman

Runs [Spotify Soloist](https://developer.spotify.com/personal/documentation/soloist/)
in a rootless podman container, playing to the host's PipeWire.

No `--userns keep-id`, no `--privileged`, no `--security-opt`, no SELinux
relabel (NixOS has no SELinux). Container root maps to your host user, so it
can open your PipeWire socket and files it writes to the state dir are owned
by you.

## What the image sets

- `STATE_DIRECTORY=/state/data`, `CACHE_DIRECTORY=/state/cache`: the daemon
  and `soloist ctl` both default to these, so bind-mount one host dir at `/state`.
- `PIPEWIRE_RUNTIME_DIR=/run/pipewire`: mount the host socket at
  `/run/pipewire/pipewire-0`.
- Default args: `--device-name=Soloist --ws=127.0.0.1:0`. `--ws` is needed for
  `soloist ctl`; it finds the port via `ws.addr`/`ws.port` in the data dir.
- `pipewire-bin` is installed because soloist only uses PipeWire if
  `/usr/share/pipewire/client.conf` exists; otherwise it falls back to PulseAudio.

## Usage

```sh
podman build -t soloist .

STATE=`pwd`/state # any host dir
PW="$XDG_RUNTIME_DIR/pipewire-0:/run/pipewire/pipewire-0"

# 1. Store the API key (from developer.spotify.com/dashboard/soloist) in $STATE/data.
#    Paste the key, then Enter and Ctrl-D.
podman run --rm -i -v "$STATE:/state" soloist setup-api-key

# 2. Pair once. Needs the host network for local discovery (mDNS + ZeroConf HTTP).
#    Select "Soloist" in the (Android) Spotify app; the process stores the session and exits.
#    This requires either disabling the host's firewall, or allowing incoming 
#    udp:5353 and tcp:N for N listed as `Started ZeroConf service on port` if the following
#    command is running with a trailing `-v`. On NixOS this looks like:
#    sudo nixos-firewall-tool open udp 5353 && sudo nixos-firewall-tool open tcp <N>
podman run --rm --network host -v "$STATE:/state" -v "$PW" soloist --device-name=Soloist --pair
# If changed NixOS firewall above, reset with: sudo nixos-firewall-tool reset

# 3. Run on the default (pasta) network.
podman run -d --name soloist -v "$STATE:/state" -v "$PW" soloist

# Control
podman exec soloist soloist ctl status
podman exec soloist soloist ctl play spotify:track:...
podman exec soloist soloist ctl volume 30
```

To change the device name or add flags, pass the full arg list (it replaces the
default, so keep `--ws`):

```sh
podman run -d --name soloist -v "$STATE:/state" -v "$PW" soloist \
  --device-name=Kitchen --ws=127.0.0.1:0 --initial-volume=30
```

## Notes

- The PipeWire socket is a single-file bind mount. If the host PipeWire
  restarts, the socket is recreated and the container keeps the old one;
  restart the container.
- Soloist builds expire 90 days after build (exit code 10). Bump
  CACHE_POISON in Dockerfile and rebuild to fetch a new build.
