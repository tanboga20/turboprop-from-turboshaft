function [D, sel, shown, W, group] = weigh(D, group, sel, shown, by)
%WEIGH The end of a search: the lightest design by its drawn parts, and how sure that is.
%   [D, sel, shown, W, group] = gbd.arch.select.weigh(D, group, sel, shown, by)
%
%   The search compares its designs with a closed form of the mass of the drawn parts
%   (gbd.arch.layout.drawnMass), which leaves out what costs time: chamfers, fillets, where walls
%   and seats overlap, and shafts that the life of a bearing, their bending or a natural frequency
%   makes thicker (gbd.size.shafts). So designs may stand in the wrong order. The designs that could
%   be the lightest one therefore get their final shafts and are drawn and weighed.
%
%   D, group, sel and shown are the valid designs, their groups and the selection of
%   gbd.arch.select.pick (best, best_N, keep, why, and the index of best in D). by has the functions of
%   gbd.arch.select.weigher:
%     mass    [m, made] = mass(L): the drawn mass of a design with its final shafts [kg] and that
%             design. When made has the field holds, it says whether every condition of the sizing
%             holds. mass(L, true) may leave a design out (made []) that is known not to hold
%             without sizing it, when mass takes a second input
%     prove   [near, P] = prove(L, next): the lightest designs of the whole arrangement and how sure
%             that is (gbd.arch.select.prove), L being the lightest by the estimate and next a cell with
%             the kept designs after it; [] for no such search
%   by may also be the function mass alone.
%
%   1. The kept designs are weighed in the order of their estimate until one holds, 'first' of
%      gbd.arch.select.weighTries at most. A design that does not hold comes after every one that does,
%      whatever its mass: it is often lighter only because a shaft had to stay too thin for its
%      bearings. Only when no design holds is the lightest of all selected, as the best there is; the
%      full check then says what does not hold.
%   2. prove looks for lighter designs, also among those that the search passed over by their
%      estimate. Each of them is weighed as in step 1, and added to D and group when it is not there.
%   3. The lightest of each group is weighed too, because the app shows its mass, and the next ones of
%      the group while none of it holds, 'group' of weighTries at most.
%   Each weighed design of D gets the field mass.drawn [kg]. sel.best and sel.best_N{j} are then the
%   lightest by drawn mass of all designs weighed and of those of group j that hold; without a kept
%   design nothing is weighed. A design whose parts cannot be drawn (mass NaN) stands with its
%   estimate, and so it is shown (gbd.arch.massOf).
%   W is a struct:
%     n         how many designs were drawn to find the lightest one, 0 when that one cannot be drawn
%     first     the index in D of the lightest by the estimate
%     changed   true when another one is lighter by its drawn parts
%     undrawn   how many of the designs of steps 1 and 2 could not be drawn
%     passed    how many designs of a smaller estimate or drawn mass than the selected one were passed
%               over as they do not hold
%     failed    which designs of D were sized and do not hold (logical)
%     holds     whether the selected one does
%     proof     what prove said, P of gbd.arch.select.prove; [] without it
%     added     1xG, how many tooth sets of each group came in with step 2
%     made      the second output of mass for the selected design, for gbd.size.apply

W = struct('n', 0, 'first', shown, 'changed', false, 'undrawn', 0, 'passed', 0, ...
    'failed', false(1, numel(D)), 'holds', true, 'proof', [], 'added', zeros(1, numel(sel.best_N)), 'made', []);
if ~any(sel.keep)
    return
end
if ~isstruct(by)
    by = struct('mass', by, 'prove', []);
end
kept = find(sel.keep);
kept = kept(gbd.arch.select.order([D(kept).key]));
[drawn, made] = deal(Inf(1, numel(D)), cell(1, numel(D)));
[holds, asked] = deal(false(1, numel(D)));             % what the sizing said of a design
some = nargin(by.mass) ~= 1;                           % it may leave out designs that cannot hold
near = nearest(some);
if isempty(near)                                       % all left out: the lightest is the best there is
    near = nearest(false);
end
if ~isempty(by.prove)
    [found, W.proof] = by.prove(D(kept(1)), num2cell(D(kept(2:end))));
    for j = 1:numel(found)
        near(end + 1) = placeOf(found{j}); %#ok<AGROW>
        weighOne(near(end), false);
    end
    near = unique(near);
end
n = nnz(arrayfun(@(k) ~isnan(D(k).mass.drawn), near));
W.undrawn = numel(near) - n;
if ~isempty(W.proof)
    n = max(n, W.proof.n);
end
G = numel(sel.best_N);
lead = NaN(1, G);
for j = 1:G
    own = kept(group(kept) == j);
    if ~isempty(own)
        lead(j) = own(1);
        tries = 0;
        for k = reshape(own, 1, [])
            if tries == gbd.arch.select.weighTries('group') || any(holds(own))
                break
            end
            tries = tries + weighOne(k, some);
        end
        if tries == 0 && ~any(drawn(own) < Inf)        % all of them left out
            weighOne(own(1), false);
        end
    end
end
shown = lightest(kept);
n = n + ~any(near == shown);                           % the first of a group, lighter than all of near
if ~isnan(D(shown).mass.drawn)
    W.n = n;
end
W.changed = shown ~= W.first;
W.holds = holds(shown);
W.failed = asked & ~holds;
if W.holds
    m = arrayfun(@(d) d.key.mass, D(kept));
    W.passed = nnz(asked(kept) & ~holds(kept) & min(drawn(kept), m) < drawn(shown));
end
W.made = made{shown};
sel.best = D(shown);
for j = find(~isnan(lead))
    sel.best_N{j} = D(lightest(kept(group(kept) == j)));
end

    function near = nearest(some_)
        % The designs weighed from the lightest on until one holds.
        near = [];
        for k_ = kept
            if weighOne(k_, some_)
                near(end + 1) = k_; %#ok<AGROW>
                if holds(k_) || numel(near) == gbd.arch.select.weighTries('first')
                    return
                end
            end
        end
    end

    function k = placeOf(L)
        % The index in D of a design that prove found; one that the search had passed over is added.
        if ~isfield(D, 'stage') && isfield(L, 'stage')
            L = rmfield(L, 'stage');
        end
        k = find(arrayfun(@(d) isequal(gbd.arch.select.idOf(d), gbd.arch.select.idOf(L)), D), 1);
        if ~isempty(k)
            return
        end
        k = numel(D) + 1;
        group(k) = group(find(arrayfun(@(d) isequal(planets(d), planets(L)), D), 1));
        W.added(group(k)) = W.added(group(k)) + ~any(arrayfun(@(d) isequal(teeth(d), teeth(L)), D));
        [D(k), kept(end + 1), sel.keep(k)] = deal(orderfields(L, D), k, true);
        [drawn(k), holds(k), asked(k)] = deal(Inf, false, false);
        made{k} = [];
    end

    function tf = weighOne(k, some_)
        % Sizes, draws and weighs the design k, once; false when it was left out.
        tf = true;
        if drawn(k) < Inf
            return
        end
        if some_
            [mass, made{k}] = by.mass(D(k), true);
            tf = ~isempty(made{k});
        else
            [mass, made{k}] = by.mass(D(k));
        end
        asked(k) = true;
        if ~tf
            return
        end
        holds(k) = ~isfield(made{k}, 'holds') || made{k}.holds;
        [drawn(k), D(k).mass.drawn] = deal(mass);
        if isnan(mass)
            drawn(k) = D(k).key.mass;
        end
    end

    function k = lightest(k)
        % The first of the designs k with the smallest drawn mass, of those that hold if any does.
        if any(holds(k))
            k = k(holds(k));
        end
        [~, i] = min(drawn(k));
        k = k(i);
    end
end

function t = teeth(L)
t = gbd.arch.select.idOf(L);
t = t(cellfun(@(x) isfield(x, 'z1') || isfield(x, 'zs'), t));
end

function N = planets(L)
% The planet counts of a design, by which a run groups its designs; [] without planets.
t = teeth(L);
t = t(cellfun(@(x) isfield(x, 'N'), t));
N = cellfun(@(x) x.N, t);
end
