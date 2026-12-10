function o = weboptions(varargin)
% Octave shim: gen_model.m calls weboptions('TimeOut',10); Octave's weboptions
% only accepts 'Timeout' (case-sensitive) and errors. The value is only stored in
% model.TimeOut_options (used for live UAV REST calls, not in simulation).
  o = struct();
  for i = 1:2:numel(varargin), o.(varargin{i}) = varargin{i+1}; end
end
