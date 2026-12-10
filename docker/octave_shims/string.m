function s = string(x)
% Octave shim: MATLAB string class does not exist in Octave; the IROS_2020
% code only uses string() on a char cell element before strcmp(), so a char is
% equivalent.
  if iscell(x), s = x{1}; elseif isnumeric(x), s = num2str(x); else, s = char(x); end
end
