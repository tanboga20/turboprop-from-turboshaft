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
%   carries what the designs before it needed. Where it is lighter with its own needs, in "Hesapla" by more
%   than WORTH, it is settled once more, by itself. Then the other arrangements are settled whose design is lighter than the settled one,
%   the lightest first. The settled design takes the place of the one that was found (res.candidates), so
%   that the masses beside each other are of one kind. One that does not hold at its temperatures comes
%   after those that hold.
%   Then other designs are settled in the same way: those that a round weighed, that were lighter there than
%   the settled one and whose teeth hold, the lightest first. "Hesapla" takes one, and only one that would
%   be more than WORTH lighter if it got heavier by the same share as the design of its round. A run that
%   asks for the complete proof (S.goal_proof) takes all of them. Each finds its own needs and materials. The lightest
%   whose teeth and planet bearings hold is res, if it fails none of the short checks (gbd.audit.run) that the
%   first design passes.
%   res.R.sized.teeth then has the cause 'hot_mass', with the mass of the first design before and
%   after its settling (value and limit) [kg], the first design settled and the one taken (from and to,
%   as gbd.size.otherTeeth has them); or 'hot_own' when it is the same design with its own needs, value
%   and limit being its mass before and now. Neither is proven to be the lightest: the search compared its
%   designs without the temperatures of each.
%   res.R.sized.hot has the masses of the first design before and after (from, to) [kg], tried, how
%   many others were settled, rest, how many were lighter before and were not tried, and taken, true
%   when another run is res. near is true when none of the rest would be more than WORTH lighter than
%   res if it got heavier by the same share as the design of its round. A design found for a goal, under conditions or chosen by the user is not replaced.

[start, rounds] = deal(was.start, was.rounds);
WORTH = 0.01;                               % a difference that the estimates of an early design do not tell
[MOST, enough] = deal(1, 1 - WORTH);
if isfield(start.params, 'goal_proof') && strcmp(char(start.params.goal_proof), 'complete')
    [MOST, enough] = deal(Inf);
end
now = gbd.arch.massOf(res.R.best);
from = gbd.arch.massOf(start.R.best);
last = rounds{end};
others = [];
if isfinite(MOST)                           % the complete proof settles each design by itself
    others = lighterOthers(last, now);
end
if now <= from && isempty(others) || ~isempty(start.choice) || ~isempty(start.goal)
    return
end
[shown, itself] = nameOf(last);
[best, own, tried, faults] = deal(res, false, 0, {});
[done, names] = deal({}, {});               % the arrangements settled here, and their designs
if ~isempty(was.alone) && strcmp(shown, nameOf(res)) && isLess(run(itself, 'LeastBore', was.alone), min(enough, 1))
    r = settled(itself, 'size_round_own');
    own = isLighter(r);
    if own
        best = r;
    end
end
for c = others
    if c.mass >= gbd.arch.massOf(best.R.best)
        break
    end
    tried = tried + 1;
    r = arrangement(c);
    names{end + 1} = nameOf(last, c.code, c.R.best); %#ok<AGROW>
    if isLighter(r)
        done{end + 1} = {best, true}; %#ok<AGROW>
        [best, own] = deal(r, false);
    else
        done{end + 1} = {r, ~isLess(r)}; %#ok<AGROW>
    end
end
extra = tried;
D = weighed(rounds, now, [{shown, nameOf(res)}, was.compared, names]);
if isfinite(MOST)
    [~, order] = sort([D.hot]);
    D = D(order);
end
for k = 1:numel(D)
    if tried - extra == MOST || D(k).mass >= gbd.arch.massOf(best.R.best) ...
            || D(k).hot >= enough * gbd.arch.massOf(best.R.best)
        break
    end
    tried = tried + 1;
    r = settled(D(k).choice, 'size_round_lighter');
    if isLighter(r)
        [best, own] = deal(r, false);
    end
end
left = D(tried - extra + 1:end);
left = left([left.mass] < gbd.arch.massOf(best.R.best));
taken = ~isequal(best.choice, res.choice) || ~strcmp(best.arch, res.arch);
if own
    best.R.sized.teeth = struct('cause', 'hot_own', 'value', now, 'limit', gbd.arch.massOf(best.R.best), ...
        'from', of(res), 'to', of(best), 'proven', false);
elseif taken
    best.R.sized.teeth = struct('cause', 'hot_mass', 'value', from, 'limit', now, 'from', of(res), ...
        'to', of(best), 'proven', false);
end
res = best;
if extra > 0
    for x = done
        res.candidates = withSettled(res.candidates, x{1}{:});
    end
    res = rankedAgain(res);
end
res.R.sized.hot = struct('from', from, 'to', now, 'tried', tried, 'rest', numel(left), 'taken', taken);
if isfinite(MOST)
    res.R.sized.hot.near = all([left.hot] >= enough * gbd.arch.massOf(best.R.best));
end
if tried > 0 || taken || ~isempty(left)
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

    function r = arrangement(c)
        % the arrangement of the candidate c with the design that its search found, settled with the needs and
        % materials of its own; r.ok is false where it gets no lighter than best
        progress('size_round_lighter', NaN, NaN);
        [~, choice] = nameOf(last, c.code, c.R.best);
        keep = struct('arch', c.code, 'choice', choice, 'candidates', last.candidates, 'same', true);
        r = toldRun(start.params, [{'Keep', keep}, options], progress);
        if r.ok
            r = gbd.size.settle(r, progress, [options, {'Below', gbd.arch.massOf(best.R.best)}]);
        end
        r.arch = c.code;
    end

    function r = run(choice, varargin)
        r = toldRun(start.params, [{'Choice', choice, 'Known', last.candidates}, varargin, options], progress);
    end

    function tf = isLess(r, share)
        if nargin < 2
            share = 1;
        end
        tf = r.ok && gbd.arch.massOf(r.R.best) < share * gbd.arch.massOf(best.R.best);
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

function C = lighterOthers(r, now)
% The candidates of the run r beside the arrangement shown whose search kept its designs and found one
% lighter than now [kg], the lightest first.
C = r.candidates(strcmp({r.candidates.status}, 'ranked') & ~strcmp({r.candidates.code}, r.arch) ...
    & [r.candidates.mass] < now);
C = reshape(C, 1, []);
if ~isempty(C)
    C = C(arrayfun(@(c) isfield(c.R.in, 'variants'), C));
    [~, order] = sort([C.mass]);
    C = C(order);
end
end

function C = withSettled(C, r, holds)
% The candidates C with the settled design of the run r for its arrangement. holds is false where a check
% that the design shown passes stops it, and so does a run that gave no design: it then comes after those
% that hold (gbd.arch.rank).
k = strcmp({C.code}, r.arch);
if ~isempty(r.R)
    C(k).R = r.R;
    C(k).mass = gbd.arch.massOf(r.R.best);
    C(k).R.sized.grades = gradesOf(r);
    C(k).trace = r.candidates(strcmp({r.candidates.code}, r.arch)).trace;
else
    holds = false;
end
C(k).R.sized.holds = C(k).R.sized.holds && holds;
end

function D = weighed(rounds, now, left)
% The designs that a round drew and found lighter than now [kg], the lightest first: each once, as the
% round found it that gave it its least mass, so that the order of the rounds does not matter. Those
% named in left and those whose teeth do not hold are left out. hot is about the mass a design would get
% at its temperatures [kg]: it grows by the same share as the design shown, whose mass was that of its
% search and is now.
D = struct('name', {}, 'mass', {}, 'choice', {}, 'at', {}, 'hot', {});
for r = rounds
    first = r{1}.R.best;
    if isfield(r{1}.R, 'found')
        first = r{1}.R.found;
    end
    grown = now / gbd.arch.massOf(first);
    for c = r{1}.candidates(~cellfun(@isempty, {r{1}.candidates.R}))
        for L = reshape(c.R.designs, 1, [])
            if isfield(L.mass, 'drawn') && ~isempty(L.mass.drawn) && L.mass.drawn < now
                [name, choice] = nameOf(r{1}, c.code, L);
                D(end + 1) = struct('name', name, 'mass', L.mass.drawn, 'choice', choice, 'at', {{r{1}, c, L}}, ...
                    'hot', grown * L.mass.drawn); %#ok<AGROW>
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
