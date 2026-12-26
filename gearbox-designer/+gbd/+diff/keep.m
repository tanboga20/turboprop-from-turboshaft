function res = keep(res)
%KEEP A run result without the designs of its search, with what a comparison reads of them.
%   res = gbd.diff.keep(res) takes the valid designs (R.designs) out of the gbd.run result
%   res and out of each of its candidates: they can hold hundreds of megabytes, and nothing
%   but gbd.diff.counterTrial reads them after the run. In their place every R gets the field
%   teeth, a small struct with one row per design:
%     z          the tooth and planet counts (gbd.diff.teethOf), a column each
%     mass       mass [kg]: that of the drawn parts, or for a design that was not weighed the
%                estimate of the search moved by the difference it has for the selected design
%     ratio_err  error of the ratio (relative)
%     hunt       whether the tooth counts in mesh share no divisor
%     m          the modules, a column per stage [mm]
%   so counterTrial finds the old teeth among the designs of the new run as before. The
%   selected designs (best, best_N) stay as they are. A result without designs, or with
%   designs of another form, only loses them.

if isfield(res, 'R')
    res.R = lighter(res.R);
end
if isfield(res, 'candidates') && isstruct(res.candidates) && isfield(res.candidates, 'R')
    for k = 1:numel(res.candidates)
        res.candidates(k).R = lighter(res.candidates(k).R);
    end
end
end

function R = lighter(R)
if ~isstruct(R) || ~isscalar(R) || ~isfield(R, 'designs')
    return
end
D = R.designs;
if ~isempty(D)
    try
        R.teeth = tableOf(D, R.best);
    catch                                   % designs of another form: nothing to look up
    end
end
R.designs = [];
end

function t = tableOf(D, best)
% The table of the designs D of a run that selected best. Most of them have only the estimate of
% the search: it is moved in the ratio the drawn parts of best have to theirs, so that all the
% masses of the table can be compared with those the app shows (gbd.arch.massOf).
ratio = 1;
if ~isempty(best) && best.mass.total > 0
    ratio = gbd.arch.massOf(best) / best.mass.total;
end
n = numel(D);
t = struct('z', zeros(n, numel(gbd.diff.teethOf(D(1)))), 'mass', zeros(n, 1), 'ratio_err', zeros(n, 1), ...
    'hunt', false(n, 1), 'm', zeros(n, numel(modulesOf(D(1)))));
for k = 1:n
    L = D(k);
    t.z(k, :) = gbd.diff.teethOf(L);
    [m, weighed] = gbd.arch.massOf(L);
    if ~weighed
        m = ratio * m;
    end
    [t.mass(k), t.ratio_err(k), t.hunt(k)] = deal(m, L.key.ratio_err, L.key.hunt);
    t.m(k, :) = modulesOf(L);
end
end

function m = modulesOf(L)
% The module of each stage of a design, in their order: that of the gears of a parallel
% stage, that of a planetary stage.
m = [];
for f = {'s', 's1', 's2'}
    if isfield(L, f{1})
        s = L.(f{1});
        if isfield(s, 'g')
            m(end + 1) = s.g.mn; %#ok<AGROW>
        else
            m(end + 1) = s.m; %#ok<AGROW>
        end
    end
end
end
