function r = shaftReading(sh, shaft, in)
%SHAFTREADING The criterion of a shaft check nearest to its limit, for the message that names it.
%   r = gbd.arch.layout.shaftReading(sh, shaft, in): of the three criteria of the legacy
%   shaft_check output sh (STR-03: n_f >= nf_min, n_y >= 1, n_u >= 1), the one nearest
%   to its limit, as a reading of gbd.arch.select.reading with the code shaft of the
%   shaft ('in', 'mid', 'prop'), which the messages name in words. The architecture runs
%   give it for a shaft that finds no diameter, from the check at the largest diameter
%   its block tried (the second output of gbd.arch.layout.gearShaft, propShaft and
%   quillShaft).

r = gbd.arch.select.reading({'n_f', sh.n_f, '>=', in.nf_min, '–'; 'n_y', sh.n_yield, '>=', 1, '–'; ...
    'n_u', sh.n_ult, '>=', 1, '–'}, shaft);
end
