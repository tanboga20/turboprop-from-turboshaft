function [D, g, n_pruned] = prunedSearch(LB, gp, G, evaluate, lim, prune)
%PRUNEDSEARCH The valid designs of a search whose candidates have a lower bound of their mass.
%   [D, g, n_pruned] = gbd.arch.select.prunedSearch(LB, gp, G, evaluate, lim, prune)
%
%   A search with many candidates (the pairs of tooth sets of two stages) evaluates
%   only those that can still change its selection. LB (1xK) is a lower bound of the
%   mass of each candidate [kg] (its mass is never below it), gp (1xK) its group (1 to G,
%   such as the index of its planet counts), evaluate a function that gives the design
%   of candidate k, L = evaluate(k): a valid design with its key (gbd.arch.catalog) or []
%   when the candidate gives none; lim the limits of gbd.arch.select.pick (select_band,
%   offset_min; mass_band, optional, below) and prune false to evaluate every candidate.
%   The candidates are visited in ascending LB (equal bounds in the order of k). A
%   candidate is pruned, not evaluated, when
%     LB > m_best,j + select_band   m_best,j the mass of the lightest design of its group
%                                j found so far that passes the filters of pick (Inf
%                                before the first): its design could not enter the band
%                                of the group
%   With lim.mass_band = b above 0 the design must also be heavier than (1 + b) m_best,j: D
%   then holds every valid design within the share b of the lightest one of its group that
%   passes the filters, and so of the lightest of all, from which a goal other than the mass
%   chooses (0.1: at most 10 % heavier).
%   The bound only falls as the search goes on, and a candidate's mass is at least its
%   LB, so a pruned candidate is not within select_band of the lightest design of its
%   group that passes the filters. pick then selects from D as from every valid design:
%   the same design, overall and for each group (the designs of the whole band lie in the
%   bands of their groups too). The mass of the lightest valid design is no bound: it may
%   fail a filter, and a heavier design is then the selection. A group without a design
%   that passes the filters is evaluated whole, so its n_pruned is 0 and, when no group
%   has one, D holds every valid design.
%   D holds the valid designs evaluated, in the order of k (the order the search
%   without pruning gives them, so that pick breaks a tie the same way), g (1xn) the
%   group of each and n_pruned (1xG) the candidates of each group pruned. A count over
%   D (the valid designs, those a filter removes) is a count over the designs
%   evaluated. With prune false nothing is pruned and D holds every valid design.
%   gbd.arch.m2.run and gbd.arch.m3.run search with it.

share = 0;
if isfield(lim, 'mass_band')
    share = lim.mass_band;
end
LB = reshape(LB, 1, []);
gp = reshape(gp, 1, []);
n_pruned = zeros(1, G);
best = Inf(1, G);                           % m_best,j
found = cell(1, numel(LB));
[~, order] = sort(LB);                      % stable: equal bounds in the order of k
for k = order
    m = best(gp(k));
    if prune && LB(k) > max(m + lim.select_band, (1 + share) * m)
        n_pruned(gp(k)) = n_pruned(gp(k)) + 1;
        continue
    end
    L = evaluate(k);
    if isempty(L)
        continue
    end
    found{k} = L;
    [~, ~, keep] = gbd.arch.select.pick(L, 1, lim, 1);   % the filters of pick
    if keep
        best(gp(k)) = min(best(gp(k)), L.key.mass);
    end
end
k = find(~cellfun(@isempty, found));
D = [found{k}];
g = gp(k);
end
