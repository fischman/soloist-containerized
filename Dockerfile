FROM debian:trixie-slim

# pipewire-bin provides /usr/share/pipewire/client.conf, which soloist requires
# before it will use PipeWire (it dlopens libpipewire-0.3.so.0 and otherwise
# falls back to PulseAudio). It also pulls in libpipewire and its client modules.
RUN apt update \
 && apt install -y --no-install-recommends libatomic1 ca-certificates curl pipewire-bin \
 && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /opt/soloist \
 && curl -fsSL https://soloist-builds.spotifycdn.com/soloist_release_x86_64.tar.gz \
    | tar -xz -C /opt/soloist \
 && /opt/soloist/soloist --version

# Rootless podman maps container root to the invoking host user, so running as
# root here lets soloist open the host user's PipeWire socket and write the
# bind-mounted state directory with the host user's ownership.
#
# Both the daemon and `soloist ctl` resolve their default dirs from these, so
# `podman exec <ctr> soloist ctl <cmd>` finds the daemon (via ws.addr/ws.port
# in the data dir) without extra flags.
ENV STATE_DIRECTORY=/state/data \
    CACHE_DIRECTORY=/state/cache \
    PIPEWIRE_RUNTIME_DIR=/run/pipewire \
    PATH=/opt/soloist:$PATH

ENTRYPOINT ["/opt/soloist/soloist"]
# --ws is required for `soloist ctl` to reach the daemon. Port 0 lets the OS
# pick a free port (matters under --network host); ctl reads it from the data dir.
CMD ["--device-name=Soloist", "--ws=127.0.0.1:0"]
