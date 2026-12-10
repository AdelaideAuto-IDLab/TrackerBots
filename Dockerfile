# TrackerBots / LAVAPilot (IROS 2020) -- headless GNU Octave replication
#
# The IROS 2020 code (IROS_2020/) is MATLAB: a particle-filter tracker for
# multiple VHF radio tags plus the LAVAPilot / Renyi / Shannon UAV planners.
# This image runs it in GNU Octave 6.4 (Ubuntu 22.04) + the statistics package,
# with a few small shims in docker/octave_shims/ (see docker/REPLICATION_LOG.md).
# CPU only, no MATLAB licence needed.
#
# Build:
#   docker build -t osrr/adelaideauto-idlab__trackerbots:demo .
# Run the default demo (Monte-Carlo runs of the paper's simulation,
# 10 tags, 1 km x 1 km, void radius 50 m; prints "[demo] RESULT: PASS|FAIL"):
#   docker run --rm --name osrr_trackerbots -e NVIDIA_VISIBLE_DEVICES=void \
#       -v $PWD/out:/out osrr/adelaideauto-idlab__trackerbots:demo
# Environment knobs:
#   STRATEGIES="LAVAPilot Renyi Shannon"   planners to run (default: LAVAPilot Renyi)
#   RUNS=3                                  MC runs for LAVAPilot (info-based: INFO_RUNS, default 1)
#   SEED=1                                  base random seed
# Output: per-run lines, a Table-I-like summary, and /out/uav_*.csv, /out/tags_*.csv.
FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
        octave octave-statistics \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/TrackerBots
COPY IROS_2020 /opt/TrackerBots/IROS_2020
COPY docker /opt/TrackerBots/docker
# UAV_Control_Sets_With_Cycles.m is called by IROS_2020/Planning/ChooseAction.m
# but only shipped in ACRA_2018/JoFR_2019; the shim in docker/octave_shims is an
# adapted copy (accepts 'UseAcceleration', ChangeHeight optional).

ENV STRATEGIES="LAVAPilot Renyi" RUNS=3 INFO_RUNS=1 SEED=1
CMD ["bash", "/opt/TrackerBots/docker/run_demo.sh"]
