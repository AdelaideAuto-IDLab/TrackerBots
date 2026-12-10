function out = rand_interval(a,b)
% Copy of IROS_2020/private/rand_interval.m: Planning/ChooseAction.m calls it from
% its fallback branches, but private/ functions are only visible to IROS_2020/*.m.
    out = a + (b-a) .* rand(size(a));
end
