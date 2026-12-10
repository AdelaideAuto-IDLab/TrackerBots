% [osrr] Headless Octave driver for the IROS 2020 LAVAPilot simulation.
% Mirrors IROS_2020/demo.m (gen_model(10,'mdp_cycle',8), gen_truth with the
% default tag positions, run_pf_filter with a planning strategy), repeats it for
% several Monte-Carlo runs / strategies and prints a Table-I-like summary.
1;
function s = ifelse_str(b)
  if b, s = 'ok'; else, s = 'FAIL'; end
end
pkg load statistics
warning('off','all');
more off
root = getenv('TB_ROOT'); if isempty(root), root = '/opt/TrackerBots'; end
cd(fullfile(root,'IROS_2020'));
add_paths;
addpath(fullfile(root,'docker','octave_shims'));   % string, rand_interval, UAV_Control_Sets_With_Cycles

strategies = strsplit(strtrim(getenv('STRATEGIES')));
if isempty(strategies{1}), strategies = {'LAVAPilot','Renyi'}; end
runs      = str2double(getenv('RUNS'));      if isnan(runs), runs = 3; end
info_runs = str2double(getenv('INFO_RUNS')); if isnan(info_runs), info_runs = 1; end
seed      = str2double(getenv('SEED'));      if isnan(seed), seed = 1; end
outdir    = getenv('OUTDIR'); if isempty(outdir), outdir = '/out'; end
if ~exist(outdir,'dir'), mkdir(outdir); end

names = {'LAVAPilot','Renyi','Shannon'};
summary = {};
all_ok = true;
for s = 1:numel(strategies)
  sname = strategies{s};
  sidx = find(strcmp(names, sname));
  if isempty(sidx), error('unknown strategy %s', sname); end
  nrun = runs; if sidx > 1, nrun = info_runs; end
  R = []; FT = []; PT = []; PV = []; NF = []; WALL = [];
  for r = 1:nrun
    rand('seed', seed + r); randn('seed', seed + r);    % legacy generators: reproducible
    rand('state', seed + r); randn('state', seed + r);
    model = gen_model(10, 'mdp_cycle', 8);
    truth = gen_truth(model, 'UseDefaultBirth', true);
    t0 = tic;
    [est, meas] = run_pf_filter(model, [], truth, 'ActionStrategy', sidx);
    wall = toc(t0);
    nfound = numel(est.foundTargetList);
    if isfield(est,'stop_time'), ft = est.stop_time; else, ft = model.K; end
    pt = mean(est.planning_time);
    % minimum UAV-to-tag ground distance over the flight (void constraint check)
    kmax = ft; dmin = inf;
    for k = 2:kmax
      d = sqrt(sum((truth.X{k}(1:2,:) - meas.uav(1:2,k)).^2, 1));
      dmin = min(dmin, min(d));
    end
    fprintf('[demo] %s run %d: found %d/10 tags, flight time %d s, mean RMS %.1f m (per tag: %s), mean planning time %.3f s over %d plans, min UAV-tag dist %.1f m, wall %.0f s\n', ...
      sname, r, nfound, ft, mean(est.RMS), sprintf('%.1f ', est.RMS), pt, numel(est.planning_time), dmin, wall);
    R(end+1) = mean(est.RMS); FT(end+1) = ft; PT(end+1) = pt; PV(end+1) = dmin; NF(end+1) = nfound; WALL(end+1) = wall;
    % trajectory dump (Octave 6.4 on Ubuntu 22.04 cannot render figures headless:
    % "ft_text_renderer: invalid bounding box"), so write CSVs instead of PNGs
    try
      dlmwrite(fullfile(outdir, sprintf('uav_%s_%d.csv', sname, r)), meas.uav(:,1:ft)');
      T = zeros(model.ntarget, 6);
      for i = 1:model.ntarget
        T(i,1:3) = [i, truth.X{ft}(1:2,i)'];
        if ~isempty(est.foundX_Best{i}), T(i,4:6) = [est.foundX_Best{i}(1:2)', est.RMS(i)]; else, T(i,4:6) = NaN; end
      end
      dlmwrite(fullfile(outdir, sprintf('tags_%s_%d.csv', sname, r)), T);  % id, truth x,y (at stop), est x,y, error
    catch err
      fprintf('[demo] csv dump skipped: %s\n', err.message);
    end
  end
  ok = all(NF == 10) && mean(R) < 60;
  all_ok = all_ok && ok;
  summary(end+1,:) = {sname, nrun, mean(R), mean(PT), mean(FT), min(PV), mean(WALL), ok};
end
fprintf('\n[demo] Summary (paper Table I, 100 MC runs, MATLAB, w void: LAVAPilot RMS 18.4 m / plan 0.06 s / flight 193.3 s; Renyi 19.7 m / 4.33 s / 165.3 s; Shannon 19.5 m / 4.03 s / 165.7 s)\n');
fprintf('[demo] %-10s %5s %10s %14s %14s %16s %10s\n', 'strategy', 'runs', 'RMS (m)', 'plan time (s)', 'flight (s)', 'min dist (m)', 'wall (s)');
for i = 1:size(summary,1)
  fprintf('[demo] %-10s %5d %10.1f %14.3f %14.1f %16.1f %10.0f  %s\n', summary{i,1:7}, ifelse_str(summary{i,8}));
end
if all_ok, fprintf('[demo] RESULT: PASS\n'); else, fprintf('[demo] RESULT: FAIL\n'); exit(1); end
