#!/bin/bash

exec podman exec -it soloist soloist ctl "$@"
