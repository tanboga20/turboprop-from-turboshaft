function k = keys(H)
%KEYS The identity of each entry of a run history.
%   k = gbd.history.keys(H) is a cellstr, one per entry of H: its time (17 significant
%   digits, as the file gives the double back) and its random id.

k = arrayfun(@(e) sprintf('%.17g|%s', e.time, e.id), H, 'UniformOutput', false);
end
