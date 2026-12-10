---
venue: IROS
year: 2020
repo: AdelaideAuto-IDLab__TrackerBots
url: https://github.com/AdelaideAuto-IDLab/TrackerBots
commit: d403ddf
paper: "LAVAPilot: Lightweight UAV Trajectory Planner with Situational Awareness for Embedded Autonomy to Track and Locate Radio-tags"
languages: MATLAB, Rust (onboard SDR/telemetry tools, not part of the method), C
ros: none
upstream_docker: none
replication_files: Dockerfile, .dockerignore, docker/run_demo.sh, docker/run_demo.m, docker/octave_shims/{weboptions,string,rand_interval,UAV_Control_Sets_With_Cycles}.m
base_image: ubuntu:22.04
gpu_required: "no"
data: synthetic (simulation; bundled antenna gain .mat)
demo: GNU Octave run of the IROS_2020 simulation (10 radio tags in 1 km x 1 km, particle filter + planner, void radius 50 m), 3 LAVAPilot MC runs + 1 Renyi run, Table-I-style summary
run_command: docker build -t osrr/adelaideauto-idlab__trackerbots:demo . && docker run --rm -e NVIDIA_VISIBLE_DEVICES=void -v $PWD/out:/out osrr/adelaideauto-idlab__trackerbots:demo
result: success
result_detail: "LAVAPilot 3 runs: 10/10 tags found each, mean RMS 21.4 m, planning 0.037 s, flight 206 s (paper 18.4 m / 0.06 s / 193 s); Renyi 1 run: 10/10, RMS 25.7 m, planning 7.4 s, flight 175 s (paper 19.7 m / 4.33 s / 165 s); RESULT: PASS"
fixes: Octave weboptions rejects 'TimeOut' (shim); no string class in Octave (shim); rand_interval in private/ not visible from Planning/ (copy on path); UAV_Control_Sets_With_Cycles.m missing from IROS_2020 (adapted copy of ACRA_2018 version accepting 'UseAcceleration', optional ChangeHeight); headless figure rendering broken in Octave 6.4 so trajectories dumped as CSV
image_size: 623 MB
build_minutes: 2
work_minutes: 60
date: "2026-12-10"
---

## Summary

The IROS 2020 part of TrackerBots (`IROS_2020/`) is a MATLAB simulation: one bootstrap particle filter per VHF radio tag (RSSI measurements, Yagi antenna gain, two-ray ground reflection), plus three UAV planners. They are the proposed greedy **LAVAPilot** with a void constraint, and the information-based **Rényi** and **Shannon** planners. It runs in GNU Octave 6.4 with the statistics package. Four small shims go in `docker/octave_shims/`; one of them restores a function that the IROS_2020 folder calls but does not ship. The default container runs 3 Monte-Carlo LAVAPilot runs and 1 Rényi run of the paper's 10-tag scenario. Every run localised all 10 tags. RMS, flight time and planning time are close to the paper's Table I (100 MC runs in MATLAB): LAVAPilot planned in 0.037 s against Rényi's 7.4 s per decision. Result: PASS.

## Repository

- `IROS_2020/`: the paper's MATLAB code. `demo.m` calls `gen_model(10,'mdp_cycle',8)`, then `gen_truth`, then `run_pf_filter(...,'ActionStrategy',1)`. It uses the Statistics Toolbox (`randsample`, `mvnpdf`, `normrnd`). `viscircles` and `export_fig` appear only in the optional plotting.
- `JoFR_2019/`, `ACRA_2018/`: MATLAB code for the earlier TrackerBots papers. Not run here.
- Rust crates (`animal_detector`, `common`, `pulse_server`, `telemetry_host`, `io_proxy`): onboard software for SDR pulse detection (Airspy/HackRF on an Intel Edison), the MAVLink proxy and a REST bridge. They need hardware and do not contain the planner. The paper's Raspberry Pi Rust planner (Table II) is not in the repository.
- No Dockerfile, no ROS.

## Steps

1. Read the README, `IROS_2020/Readme.md`, `demo.m`, `run_pf_filter.m`, `Planning/ChooseAction.m`, `Gen/*` and the paper PDF (Table I). Nothing needs MATLAB-only toolboxes beyond Statistics, so I chose Octave.
2. Found that `ChooseAction.m` calls `UAV_Control_Sets_With_Cycles`, which is missing from `IROS_2020/`. LAVAPilot uses it in its "2nd option" branch, and Rényi/Shannon use it for every action set. In upstream MATLAB, the error would be caught by `run_pf_filter` and turned into a random action, so Rényi/Shannon would silently be random. The `ACRA_2018/UAV` copy rejects the `'UseAcceleration'` parameter and needs `uav_params.ChangeHeight`. I made an adapted copy in `docker/octave_shims/` that accepts the parameter and treats ChangeHeight as optional.
3. `rand_interval` lives in `IROS_2020/private/`, which `Planning/ChooseAction.m` cannot see (this is also true in MATLAB). I put a copy on the path. `string()` (MATLAB string class) gets a shim that returns a char.
4. First run: `error: weboptions: Undefined field TimeOut`. Octave's weboptions is case-sensitive (`Timeout`). Added a shim that returns a plain struct; it is only used for live REST calls.
5. Wrote `docker/run_demo.m`. It seeds the RNG for each run, runs the requested strategies, computes found tags, RMS, flight time, mean planning time and the minimum UAV-to-tag ground distance, and prints a Table-I-like summary. PASS means every run found all 10 tags and the mean RMS is below 60 m.
6. Trajectory PNG plots failed: `__go_axes__: ft_text_renderer: invalid bounding box` with both the gnuplot and the default toolkit, even with fontconfig, DejaVu and FreeFont installed. I replaced them with CSV dumps (`/out/uav_*.csv`, `/out/tags_*.csv`).
7. Full default run: ~16 min with `--cpus=3`. LAVAPilot takes ~3.5 min per run (~1 filter step/s) and Rényi ~5.5 min (~7 s per planning decision).

## Result

```
[demo] LAVAPilot run 1: found 10/10 tags, flight time 194 s, mean RMS 14.8 m (per tag: 16.2 19.9 2.7 12.5 9.9 12.3 8.8 30.8 21.3 13.2 ), mean planning time 0.037 s over 23 plans, min UAV-tag dist 44.2 m, wall 199 s
[demo] LAVAPilot run 2: found 10/10 tags, flight time 223 s, mean RMS 33.0 m (per tag: 11.8 32.4 9.0 26.4 10.2 11.7 2.1 23.9 18.7 183.6 ), mean planning time 0.036 s over 26 plans, min UAV-tag dist 48.6 m, wall 223 s
[demo] LAVAPilot run 3: found 10/10 tags, flight time 202 s, mean RMS 16.4 m (per tag: 8.3 19.4 8.3 9.4 29.4 32.6 2.3 4.4 12.6 37.5 ), mean planning time 0.037 s over 24 plans, min UAV-tag dist 38.4 m, wall 196 s
[demo] Renyi run 1: found 10/10 tags, flight time 175 s, mean RMS 25.7 m (per tag: 27.6 24.6 1.5 48.6 10.2 43.9 7.8 31.2 9.3 52.5 ), mean planning time 7.373 s over 20 plans, min UAV-tag dist 50.0 m, wall 324 s

[demo] Summary (paper Table I, 100 MC runs, MATLAB, w void: LAVAPilot RMS 18.4 m / plan 0.06 s / flight 193.3 s; Renyi 19.7 m / 4.33 s / 165.3 s; Shannon 19.5 m / 4.03 s / 165.7 s)
[demo] strategy    runs    RMS (m)  plan time (s)     flight (s)     min dist (m)   wall (s)
[demo] LAVAPilot      3       21.4          0.037          206.3             38.4        206  ok
[demo] Renyi          1       25.7          7.373          175.0             50.0        324  ok
[demo] RESULT: PASS
```

The qualitative claims hold. LAVAPilot plans about 200x faster than Rényi (0.037 s vs 7.4 s per decision, a 99.5% reduction; the paper reports 98.5%). Rényi takes a shorter flight (175 s vs 206 s; the paper has 165 vs 193). The RMS values are in the same range, given only 3 + 1 runs instead of 100. LAVAPilot run 2 contains one outlier tag (183.6 m): that tag's particle cloud collapsed (std < 15 m) on a wrong mode.

## How to reproduce

```
git clone -b osrr-replication https://github.com/OpenSourceRoboticsRepos/AdelaideAuto-IDLab__TrackerBots.git
cd AdelaideAuto-IDLab__TrackerBots
docker build -t osrr/adelaideauto-idlab__trackerbots:demo .
mkdir -p out
docker run --rm --name osrr_trackerbots -v $PWD/out:/out osrr/adelaideauto-idlab__trackerbots:demo
# options: -e STRATEGIES="LAVAPilot Renyi Shannon" -e RUNS=10 -e INFO_RUNS=2 -e SEED=1
```

On hosts whose default Docker runtime is nvidia, add `-e NVIDIA_VISIBLE_DEVICES=void`. No GPU is needed.

## Limitations / notes

- Octave instead of MATLAB 2019b, with different RNG streams, so individual runs are not identical to the authors'. Only a few MC runs were done (the paper used 100). Shannon was not run by default; it is enabled with `STRATEGIES=...Shannon`.
- The "void" constraint applies to the particle estimate (P_void >= 0.8), not to the true positions. The minimum true UAV-to-tag distance can therefore drop below 50 m (38.4 m in LAVAPilot run 3).
- Without the restored `UAV_Control_Sets_With_Cycles.m`, the upstream IROS_2020 folder would make Rényi/Shannon fall back to random actions (the error is caught and logged).
- `target_frequency` in `gen_model.m` has 11 entries for 10 tags (an upstream off-by-one). It is harmless because only the first 10 are used.
- Headless plots don't work in Octave 6.4 here, so the results are written as CSV instead of figures. The field experiments, the onboard Rust stack and the Raspberry Pi timing (Table II) need hardware and were not replicated.
