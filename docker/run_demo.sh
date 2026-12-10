#!/bin/bash
# [osrr] Entry point: run the LAVAPilot simulation demo in Octave (headless).
set -o pipefail
mkdir -p "${OUTDIR:-/out}"
exec octave-cli --no-gui --norc -W /opt/TrackerBots/docker/run_demo.m
