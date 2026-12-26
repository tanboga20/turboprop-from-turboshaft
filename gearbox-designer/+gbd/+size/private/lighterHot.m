function res = lighterHot(res, was, progress, options)
%LIGHTERHOT The lightest settled design where the settling made the one of the search heavier.
%   res = lighterHot(res, was, progress, options): res is the settled design (gbd.size.settle, whose
%   progress and options these are) and was what its settling went through:
%     start      the run before it was settled
%     rounds     the runs of its rounds, the first one first
%     alone      what the design of the last round needs by itself (the option 'LeastBore' of gbd.run),
%                [] when no other design asked for anything
%     compared   names of designs (nameOf) whose needs a round gave to every design: it found a lighter one
%   The search compares its designs before their temperatures are known. The design of a later round
%   carries what the designs before it needed. Where it is lighter with its own needs, it is settled once
%   more, by itself. Then other designs are settled in the same way: those that a round weighed, that were
%   lighter there than the settled one and whose teeth hold, the lightest first. "Hesapla" takes one, as
%   it lasts about as long as a round, and a run that asks for the complete proof (S.goal_proof) all of
%   them. Each finds its own needs and materials. The lightest whose teeth and planet bearings hold is
%   res, if it fails none of the short checks (gbd.audit.run) that the first design passes.
%   res.R.sized.teeth then has the cause 'hot_mass', with the mass of the first design before and
%   after its settling (value and limit) [kg], the first design settled and the one taken (from and to,
%   as gbd.size.otherTeeth has them); or 'hot_own' when it is the same design with its own needs, value
%   and limit being its mass before and now. Neither is proven to be the lightest: the search compared its
%   designs without the temperatures of each.
%   res.R.sized.hot has the masses of the first design before and after (from, to) [kg], tried, how
%   many others were settled, rest, how many were lighter before and were not tried, and taken, true
%   when another run is res. A design found for a goal, under conditions or chosen by the user is not
%   replaced.

[start, rounds] = deal(was.start, was.rounds);
MOST = 1;
if isfield(start.params, 'goal_proof') && strcmp(char(start.params.goal_proof), 'complete')
    MOST = Inf;
end
now = gbd.arch.massOf(res.R.best);
from = gbd.arch.massOf(start.R.best);
if now <= from || ~isempty(start.choice) || ~isempty(start.goal)
    return
end
last = rounds{end};
[shown, itself] = nameOf(last);
[best, own, tried, faults] = deal(res, false, 0, {});
if ~isempty(was.alone) && strcmp(shown, nameOf(res)) && isLess(run(itself, 'LeastBore', was.alone))
    r = settled(itself, 'size_round_own');
    own = isLighter(r);
    if own
        best = r;
    end
end
D = weighed(rounds, now, [{shown, nameOf(res)}, was.compared]);
for k = 1:numel(D)
    if tried == MOST || D(k).mass >= gbd.arch.massOf(best.R.best)
        break
    end
    tried = tried + 1;
    r = settled(D(k).choice, 'size_round_lighter');
    if isLighter(r)
        [best, own] = deal(r, false);
    end
end
rest = nnz([D(tried + 1:end).mass] < gbd.arch.massOf(best.R.best));
taken = ~isequal(best.choice, res.choice);
if own
    best.R.sized.teeth = struct('cause', 'hot_own', 'value', now, 'limit', gbd.arch.massOf(best.R.best), ...
        'from', of(res), 'to', of(best), 'proven', false);
elseif taken
    best.R.sized.teeth = struct('cause', 'hot_mass', 'value', from, 'limit', now, 'from', of(res), ...
        'to', of(best), 'proven', false);
end
res = best;
res.R.sized.hot = struct('from', from, 'to', now, 'tried', tried, 'rest', rest, 'taken', taken);
if tried > 0 || taken
    res = gbd.size.withRunning(res);        % nothing is calculated again: its step says it
end

    function r = settled(choice, why)
        % the design choice, settled by itself; r.ok is false where it gets no lighter than best
        progress(why, NaN, NaN);
        r = run(choice);
        if r.ok
            r = gbd.size.settle(inPlaceOf(r, last), progress, [options, {'Below', gbd.arch.massOf(best.R.best)}]);
        end
    end

    function r = run(choice, varargin)
        r = toldRun(start.params, [{'Choice', choice, 'Known', last.candidates}, varargin, options], progress);
    end

    function tf = isLess(r)
        tf = r.ok && gbd.arch.massOf(r.R.best) < gbd.arch.massOf(best.R.best);
    end

    function tf = isLighter(r)
        tf = isLess(r) && isempty(gbd.size.toothFault(r)) && isempty(planetFault(r));
        if tf
            new = failed(r);
            if ~isempty(new) && isempty(faults)
                faults = [{''}, failed(res)];
            end
            tf = all(ismember(new, faults));
        end
    end
end

function D = weighed(rounds, now, left)
% The designs that a round drew and found lighter than now [kg], the lightest first: each once, as the
% round found it that gave it its least mass, so that the order of the rounds does not matter. Those
% named in left and those whose teeth do not hold are left out.
D = struct('name', {}, 'mass', {}, 'choice', {}, 'at', {});
for r = rounds
    for c = r{1}.candidates(~cellfun(@isempty, {r{1}.candidates.R}))
        for L = reshape(c.R.designs, 1, [])
            if isfield(L.mass, 'drawn') && ~isempty(L.mass.drawn) && L.mass.drawn < now
                [name, choice] = nameOf(r{1}, c.code, L);
                D(end + 1) = struct('name', name, 'mass', L.mass.drawn, 'choice', choice, 'at', {{r{1}, c, L}}); %#ok<AGROW>
            end
        end
    end
end
D = D(~ismember({D.name}, left));
[~, order] = sort({D.name});
[~, k] = sort([D(order).mass]);             % equal ones by their names
D = D(order(k));
[~, k] = unique({D.name}, 'stable');
D = D(k);
D = D(arrayfun(@(d) teethHold(d.at{:}), D));
end

function f = failed(r)
% The short checks that the design of r fails.
A = gbd.audit.run(r).rows;
f = reshape({A(strcmp({A.state}, 'fail')).id}, 1, []);
end

function tf = teethHold(r, c, L)
% Whether the teeth of the design L of the candidate c of the run r hold in the first, short check.
st = [];
if isfield(L, 'stage')
    st = L.stage;
end
tf = isempty(gbd.size.toothFault(gbd.goal.asResult(r.params, c.code, c.R.in, L, st), true));
end

function t = of(r)
[~, c] = nameOf(r);
t = struct('arch', c.arch, 'teeth', c.teeth, 'stage', c.stage, 'mass', gbd.arch.massOf(r.R.best));
end
