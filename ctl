#!/bin/bash

set -euo pipefail

if [[ "${1:-}" == "dj" ]]; then
  set -- play "spotify:playlist:37i9dQZF1EYkqdzj48dyYq" "${@:2}"
fi

exec podman exec -it soloist soloist ctl "$@"
