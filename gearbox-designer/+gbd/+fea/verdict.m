function V = verdict(R, words)
%VERDICT What the calculations of one finite element analysis say about a gearbox, in short.
%   V = gbd.fea.verdict(R) for the results R of one analysis (gbd.fea.compute, one per gear,
%   stage or load) is a struct with
%     state       'finding' when a check of one of them is not passed, else 'not_evaluated'
%                 when one could not be made, else 'pass' (gbd.calc.shared.overallState)
%     k           the number in R of the calculation that decides
%     check       its check that decides: of those not passed the one furthest beyond its
%                 limit, of the passed ones the one nearest to its limit, and the first of
%                 those that could not be made when there is no other. A check of the
%                 calculation itself (is the mesh fine enough, do two methods agree, does the
%                 heat balance) decides only when it is the one that is not passed. [] for a
%                 result without a check
%     atLeast     true when the value must not be below the limit, false when not above it
%     use         how much of the limit is used, 1 at the limit (NaN without a limit)
%     meaning_tr, meaning_en   what it means, in one sentence: that of the check
%                 (gbd.calc.<analysis>.story), or why it could not be made
%     passed, failed, open     how many checks there are of each kind in all of R
%     why_tr, why_en           why the first of the open ones could not be made, '' without one
%   gbd.fea.verdict(R(k)) says the same of one calculation, and gbd.fea.verdict(R, false)
%   leaves the sentence out.

SELF = {'mesh', 'mesh_convergence', 'heat_balance', 'second_method', 'second'};
V = struct('state', 'not_evaluated', 'k', 1, 'check', [], 'atLeast', false, 'use', NaN, 'meaning_tr', '', ...
    'meaning_en', '', 'passed', 0, 'failed', 0, 'open', 0, 'why_tr', '', 'why_en', '');
best = -Inf;
every = [];
for k = 1:numel(R)
    for c = reshape(R(k).out.checks, 1, [])
        if strcmp(c.state, 'not_evaluated') && isempty(V.why_tr)
            [V.why_tr, V.why_en] = deal(c.reason_tr, c.reason_en);
        end
        every = [every, struct('state', c.state)]; %#ok<AGROW>
        [use, atLeast] = share(c);
        rank = 1e3 * find(strcmp(c.state, {'not_evaluated', 'pass', 'finding'}));
        if ~isnan(use)
            rank = rank + min(use, 900);
        end
        if any(strcmp(c.id, SELF)) && ~strcmp(c.state, 'finding')
            rank = rank / 1e4;                      % behind every check of the gearbox
        end
        if rank > best
            best = rank;
            [V.k, V.check, V.atLeast, V.use] = deal(k, c, atLeast, use);
        end
    end
end
if isempty(every)
    return
end
V.state = gbd.calc.shared.overallState(every);
V.passed = nnz(strcmp({every.state}, 'pass'));
V.failed = nnz(strcmp({every.state}, 'finding'));
V.open = nnz(strcmp({every.state}, 'not_evaluated'));
if nargin < 2 || words
    [V.meaning_tr, V.meaning_en] = meaning(R(V.k), V.check);
end
end

function [use, atLeast] = share(c)
% How much of its limit a check uses, and on which side of the limit it must stay: a check
% that is passed with a value above the limit, or not passed with one below, has a least value.
[use, atLeast] = deal(NaN, false);
if isempty(c.value) || isempty(c.limit) || ~isfinite(c.value) || ~isfinite(c.limit) || ...
        ~any(strcmp(c.state, {'pass', 'finding'}))
    return
end
atLeast = strcmp(c.state, 'pass') == (c.value > c.limit);
if atLeast
    use = c.limit / c.value;
elseif c.limit ~= 0
    use = c.value / c.limit;
end
end

function [tr, en] = meaning(r, c)
[tr, en] = deal(c.reason_tr, c.reason_en);
if strcmp(c.state, 'not_evaluated')
    t = gbd.fea.unknown(r);                         % the values by their names, not by their table
    if ~isempty(t{1})
        [tr, en] = t{:};
    end
    return
end
Y = gbd.calc.(r.analysis).story(r.in, r.out);
if isfield(Y.meaning, c.id)
    m = Y.meaning.(c.id);
    [tr, en] = deal(m.([c.state '_tr']), m.([c.state '_en']));
end
end
