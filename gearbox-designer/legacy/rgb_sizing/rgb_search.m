function R = rgb_search(in)
%RGB_SEARCH  Step 1.3 search of layout O without files: every valid design and the selection.
%   R = rgb_search(in)
%
%   NEW FILE, not one of the unchanged copies of this folder. It is derived from
%   run_rgb_sizing (turboprop-from-turboshaft, calc/rgb_sizing, commit f9147e8): the
%   same search and the same selection rule, without the files, the plot, the test run
%   and the printed summary of run_rgb_sizing.
%
%   Sizes stage 1 for every first-stage tooth pair and stage 2 for every valid
%   tooth-count set (tooth_sets), then the shafts, bearings, critical speeds and mass of
%   every set with both stages (rgb_layout). A design is valid if both stages are found
%   and it meets the DN limit and DYN-01. Selection: the lightest valid design is found;
%   among the designs within select_band of it, those whose sun-planet and planet-ring
%   meshes are both hunting-tooth come first, then the smallest ratio error, then the
%   lower mass. The selection is made for each planet count and over all.
%
%   in comes from rgb_inputs (default) or gbd.arch.m1.toLegacyInputs.
%   Output struct R, with the fields of run_rgb_sizing: in, n_sets and n_designs (per
%   N), designs (struct array of rgb_layout outputs), best_N (selected design for each
%   N, [] where N has no valid design), best (overall). Unlike run_rgb_sizing, an empty
%   search does not stop with an error: without any tooth set or valid design the counts
%   are zero, designs is empty and best is [].
%
%   Source: Phase 1 report, Section 3 ("Method: mass and selection" and "MATLAB tool").
%   Compared with run_rgb_sizing in tests/M1Test.m.

if nargin < 1 || isempty(in)
    in = rgb_inputs();
end

% Every valid tooth-count set; stage 1 depends only on the first-stage pair
S = tooth_sets(in);
designs = {};
key = [];
for k = 1:numel(S)
    t = S(k);
    if ~isequal(key, [t.z1, t.z2])
        key = [t.z1, t.z2];
        s1 = size_stage1(t.z1, t.z2, in);
    end
    if isempty(s1), continue, end
    s2 = size_stage2(t, in);
    if isempty(s2), continue, end
    L = rgb_layout(t, s1, s2, in);
    if ~isempty(L) && L.checks_ok
        designs{end + 1} = L;               %#ok<AGROW>
    end
end
D = [designs{:}];
N_of = arrayfun(@(d) d.t.N, D);
N_sets = [];
if ~isempty(S)
    N_sets = [S.N];
end

% Selection for each planet count and over all
R.in = in;
R.n_sets = arrayfun(@(N) sum(N_sets == N), in.N_list);
R.n_designs = arrayfun(@(N) sum(N_of == N), in.N_list);
R.designs = D;
R.best_N = {};
for j = 1:numel(in.N_list)
    DN = D(N_of == in.N_list(j));
    if isempty(DN)
        R.best_N{j} = [];
    else
        R.best_N{j} = DN(select_design(DN, in));
    end
end
R.best = [];
if ~isempty(D)
    R.best = D(select_design(D, in));
end
end

function k = select_design(D, in)
% Index into D of the selected design (rule in the header), as in run_rgb_sizing
m = arrayfun(@(d) d.mass.total, D);
near = find(m <= min(m) + in.select_band);
key = zeros(numel(near), 3);
for j = 1:numel(near)
    t = D(near(j)).t;
    key(j, :) = [~(t.hunt_sp && t.hunt_pr), abs(t.i / in.i_target - 1), m(near(j))];
end
[~, order] = sortrows(key);
k = near(order(1));
end
