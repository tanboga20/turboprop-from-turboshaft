function t = setsOf(in)
% The tooth sets of M1 (tooth_sets) for the sizing inputs in, kept while what they are listed from
% stays the same: checking sixty thousand sets takes a second.
READ = {'z1_range', 'u1_range', 'N_list', 'zs_range', 'zp_range', 'i_target', 'i_tol', 'tip_clear_min'};
key = rmfield(in, setdiff(fieldnames(in), READ));    % all that tooth_sets reads
t = gbd.calc.shared.remember('sets_M1', key, @() tooth_sets(in), 2);
end
