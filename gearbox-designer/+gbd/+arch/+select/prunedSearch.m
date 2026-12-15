function [D, g, n_pruned] = prunedSearch(LB, gp, G, evaluate, lim, prune)
%PRUNEDSEARCH The valid designs of a search whose candidates have a lower bound of their mass.
%   [D, g, n_pruned] = gbd.arch.select.prunedSearch(LB, gp, G, evaluate, lim, prune)
%
%   A search with many candidates (the pairs of tooth sets of two stages) evaluates
%   only those that can still change its selection. LB (1xK) is a lower bound of the
%   mass of each candidate [kg] (its mass is never below it), gp (1xK) its group (1 to G,
%   such as the index of its planet counts), evaluate a function that gives the design
%   of candidate k, L = evaluate(k): a valid design with its key (gbd.arch.catalog) or []
%   when the candidate gives none; lim the limits of gbd.arch.select.pick (m_max,
%   select_band, offset_min) and prune false to evaluate every candidate.
%   The candidates are visited in ascending LB (equal bounds in the order of k). A
%   candidate is pruned, not evaluated, when
%     LB > max(m_max, m_v)       m_v the mass of the lightest valid design found so far
%                                (Inf before the first): its design could pass neither
%                                the mass limit nor be the lightest valid design
%     LB > m_best,j + select_band   m_best,j the mass of the lightest design of its group
%                                j found so far that passes the filters of pick (Inf
%                                before the first): its design could not enter the band
%                                of the group
%   Both bounds only fall as the search goes on, and a candidate's mass is at least its
%   LB, so a pruned candidate is neither within the mass limit nor the lightest valid
%   design nor within select_band of the lightest design of its group that passes the
%   filters. pick then selects from D as from every valid design: the same design,
%   overall and for each group (the designs of a group's band are those of the whole
%   band too), the same lightest valid design when the mass limit removes every one,
%   and the same designs within the mass limit when a later filter removes those.
%   D holds the valid designs evaluated, in the order of k (the order the search
%   without pruning gives them, so that pick breaks a tie the same way), g (1xn) the
%   group of each and n_pruned (1xG) the candidates of each group pruned. A count over
%   D (the valid designs, those a filter removes) is a count over the designs
%   evaluated. With prune false nothing is pruned and D holds every valid design.
%   gbd.arch.m2.run and gbd.arch.m3.run search with it.

LB = reshape(LB, 1, []);
gp = reshape(gp, 1, []);
n_pruned = zeros(1, G);
best = Inf(1, G);                           % m_best,j
m_v = Inf;
found = cell(1, numel(LB));
[~, order] = sort(LB);                      % stable: equal bounds in the order of k
for j = 1:numel(order)
    k = order(j);
    if prune && LB(k) > max(lim.m_max, m_v)
        rest = order(j:end);                % the bound only falls: the rest is pruned too
        n_pruned = n_pruned + accumarray(reshape(gp(rest), [], 1), 1, [G 1]).';
        break
    end
    if prune && LB(k) > best(gp(k)) + lim.select_band
        n_pruned(gp(k)) = n_pruned(gp(k)) + 1;
        continue
    end
    L = evaluate(k);
    if isempty(L)
        continue
    end
    found{k} = L;
    m_v = min(m_v, L.key.mass);
    [~, ~, keep] = gbd.arch.select.pick(L, 1, lim, 1);   % the filters of pick
    if keep
        best(gp(k)) = min(best(gp(k)), L.key.mass);
    end
end
k = find(~cellfun(@isempty, found));
D = [found{k}];
g = gp(k);
end
