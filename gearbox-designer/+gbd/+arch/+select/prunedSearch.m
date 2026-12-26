function [D, g, n_pruned] = prunedSearch(LB, gp, G, evaluate, lim, prune, room)
%PRUNEDSEARCH The valid designs of a search whose candidates have a lower bound of their mass.
%   [D, g, n_pruned] = gbd.arch.select.prunedSearch(LB, gp, G, evaluate, lim, prune, room)
%
%   A search with many candidates (the pairs of tooth sets of two stages) evaluates
%   only those that can still change its selection. LB (1xK) is a lower bound of the
%   mass of each candidate [kg] (its mass is never below it), gp (1xK) its group (1 to G,
%   such as the index of its planet counts), evaluate a function that gives the design
%   of candidate k, L = evaluate(k): a valid design with its key (gbd.arch.catalog) or []
%   when the candidate gives none; lim the limits of gbd.arch.select.pick (offset_min;
%   mass_band and weigh, optional, below) and prune false to evaluate every candidate.
%   The candidates are visited in ascending LB (equal bounds in the order of k). A
%   candidate is pruned, not evaluated, when
%     LB > m_best,j                m_best,j the mass of the lightest design of its group
%                                j found so far that passes the filters of pick (Inf
%                                before the first)
%   With lim.mass_band = b above 0 it is LB > (1 + b) m_best,j: D then holds every valid
%   design within the share b of the lightest one of its group that passes the filters, from
%   which a goal other than the mass chooses (0.1: at most 10 % heavier).
%   With lim.weigh true D also holds the designs that gbd.arch.select.weigh may weigh at the end:
%   the lightest ones of all groups, as many as it weighs while none holds (weighTries). room (optional, [] without) is the handle of gbd.arch.select.propRoom:
%   a design whose carrier has no room for the propeller shaft its bearings need is in D, but it is
%   no bound and none of these.
%   A pruned candidate cannot be the lightest design, overall or of its group, so pick selects
%   the same design from D as from every valid design. A design that fails a filter is no
%   bound. A group without a design that passes the filters is evaluated whole, so its
%   n_pruned is 0 and, when no group has one, D holds every valid design.
%   D holds the valid designs evaluated, in the order of k (the order the search
%   without pruning gives them, so that pick breaks a tie the same way), g (1xn) the
%   group of each and n_pruned (1xG) the candidates of each group pruned. A count over
%   D (the valid designs, those a filter removes) is a count over the designs
%   evaluated. With prune false nothing is pruned and D holds every valid design.
%   gbd.arch.m2.run and gbd.arch.m3.run search with it.

[share, most] = deal(0, 0);
if isfield(lim, 'mass_band')
    share = lim.mass_band;
end
if isfield(lim, 'weigh') && lim.weigh
    most = gbd.arch.select.weighTries('first');
end
LB = reshape(LB, 1, []);
gp = reshape(gp, 1, []);
n_pruned = zeros(1, G);
best = Inf(1, G);                           % m_best,j
light = zeros(1, 0);                        % the masses of the designs that pass
weighed = 0;                                % the bound of the designs to weigh
if most > 0
    weighed = Inf;
end
found = cell(1, numel(LB));
[~, order] = sort(LB);                      % stable: equal bounds in the order of k
for k = order
    if prune && LB(k) > max((1 + share) * best(gp(k)), weighed)
        n_pruned(gp(k)) = n_pruned(gp(k)) + 1;
        continue
    end
    L = evaluate(k);
    if isempty(L)
        continue
    end
    found{k} = L;
    [~, ~, keep] = gbd.arch.select.pick(L, 1, lim, 1);   % the filters of pick
    if keep && (nargin < 7 || isempty(room) || room(L) > 0)
        best(gp(k)) = min(best(gp(k)), L.key.mass);
        if most > 0
            light(end + 1) = L.key.mass; %#ok<AGROW>
            weighed = nearest(light, most);
        end
    end
end
k = find(~cellfun(@isempty, found));
D = [found{k}];
g = gp(k);
end

function m = nearest(mass, most)
% The bound above which no design is among the most lightest ones: Inf while there are fewer.
m = Inf;
if numel(mass) >= most
    mass = mink(mass, most);
    m = mass(end);
end
end
