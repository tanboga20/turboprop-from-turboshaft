function rows = planetaryCounts(counts, sets, N_list)
%PLANETARYCOUNTS The count rows of the tooth-count rules of a planetary stage in teeth.rules.
%   rows = gbd.arch.entries.planetaryCounts(counts, sets, N_list)
%
%   counts holds the sets that pass each rule in turn (gbd.arch.stage.planetarySets,
%   second output: space, window, published, assembly, gap), sets the sets left and
%   N_list the planet counts searched. rows is an n x 3 cell of output rows {name,
%   value, unit}: n_space, n_ratio, n_published, n_assembly and n_gap, then n_sets,N=<N>
%   for each planet count, the sets of that count. gbd.arch.m2.run and gbd.arch.m4.run
%   give their entry teeth.rules these rows.

rows = {
    'n_space',      counts.space,      '–'
    'n_ratio',      counts.window,     '–'
    'n_published',  counts.published,  '–'
    'n_assembly',   counts.assembly,   '–'
    'n_gap',        counts.gap,        '–'
    };
for j = 1:numel(N_list)
    rows(end + 1, :) = {sprintf('n_sets,N=%d', N_list(j)), nnz([sets.N] == N_list(j)), '–'}; %#ok<AGROW>
end
end
