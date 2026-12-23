function T = nasaPairs()
%NASAPAIRS The index against the noise NASA measured on its test gears.
%   T = gbd.calc.noise.nasaPairs() is a table with a row per pair of involute gears, no. 1 to 6 of
%   NASA TM-106647, at each of the six test conditions (3000, 4000 and 5000 rpm; 1361 and 2269
%   lbf in on the pinion), with the variables
%     pair, n, T    number, speed [rpm] and torque [N·m] of the pinion
%     index         gbd.calc.noise.index there
%     measured      sound power of the first three mesh frequencies together [dB re 1 pW], read
%                   off its Figs. 1 to 3 (data/noise_nasa.csv, within 0.5 dB); of pair 1 the
%                   mean of its three builds
%     d_index, d_measured   both less those of pair 1 at the same speed and torque
%   All pairs have 25 and 31 teeth, a transverse module of 3.175 mm, a width of 31.75 mm and a
%   relief that starts at the pitch point. Pair 4 is double helical: each helix has half the width,
%   the load and the overlap ratio of its Table 2, and both work alike. The relief of pair 1 is 20.3 um at both ends (its Fig. 5),
%   those of pairs 2 to 6 differ "a small amount", which the report does not give: all are taken
%   as that of pair 1. The two pairs with teeth that are no involutes, 7 and 8, are in the
%   data and not here: the index knows involutes only.
%   The factor 0.49 of the index comes from the same tests, so the size of the differences is no
%   independent check; their order is.

persistent kept
if isempty(kept)
    root = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));
    D = gbd.lib.readLibrary(fullfile(root, 'data', 'noise_nasa.csv'), {'pair', 'alpha_t_deg', 'beta_deg', ...
        'eps_alpha', 'eps_beta', 'n_rpm', 'T_lbfin', 'L1_dB', 'L2_dB', 'L3_dB'});
    D = D(D.pair <= 6, :);
    level = 10 * log10(sum(10.^([D.L1_dB, D.L2_dB, D.L3_dB] / 10), 2));
    [G, pair, n, torque] = findgroups(D.pair, D.n_rpm, D.T_lbfin);
    first = splitapply(@(k) k(1), (1:height(D))', G);
    kept = table(pair, n, torque * 0.112984829, 'VariableNames', {'pair', 'n', 'T'});
    kept.index = arrayfun(@(k, n, T) indexOf(D(k, :), n, T), first, kept.n, kept.T);
    kept.measured = splitapply(@mean, level, G);
    base = kept(kept.pair == 1, :);
    [~, at] = ismember(kept(:, {'n', 'T'}), base(:, {'n', 'T'}));
    kept.d_index = kept.index - base.index(at);
    kept.d_measured = kept.measured - base.measured(at);
end
T = kept;
end

function I = indexOf(r, n, T)
g = struct('z1', 25, 'z2', 31, 'b', 31.75, 'internal', false, 'beta', deg2rad(r.beta_deg), ...
    'alpha_t', deg2rad(r.alpha_t_deg), 'd1', 25 * 3.175, 'eps_alpha', r.eps_alpha, 'eps_beta', r.eps_beta / (1 + (r.pair == 4)));
I = gbd.calc.noise.index(struct('g', g, 'T1', T, 'n1', n, 'count', 1, 'z_c', 0, 'C_a', 20.3, 'L', r.eps_alpha / 2));
end
