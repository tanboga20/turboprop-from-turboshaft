function res = lighterHot(res, was, progress, options)
%LIGHTERHOT The settled design beside the other arrangements, and a lighter one where there is one.
%   res = lighterHot(res, was, progress, options): res is the settled design (gbd.size.settle, whose
%   progress and options these are) and was what its settling went through:
%     start      the run before it was settled
%     rounds     the runs of its rounds, the first one first
%     alone      what the design of the last round needs by itself (the option 'LeastBore' of gbd.run),
%                [] when no other design asked for anything
%     compared   names of designs (nameOf) whose needs a round gave to every design: it found a lighter one
%     cold       the mass that the design shown had before it was settled [kg]
%   The search compares its designs before their temperatures are known. The design of a later round
%   carries what the designs before it needed. Where it is lighter with its own needs, in "Hesapla" by more
%   than WORTH, it is settled once more, by itself. Then every other arrangement is settled to its end with
%   the design that its search found, the lightest first, so that the masses in res.candidates are of one
%   kind. One that is lighter and holds takes the place of res. One that does not hold leaves the list:
%   its row has no design, no mass and no place any more, and says why. So does the arrangement whose design
%   was given up for its teeth or its planet bearings (gbd.size.otherTeeth). It does not hold when it has no
%   design at its temperatures, when its teeth or its planet bearings fail, or when it fails one of the
%   short checks (gbd.audit.run) that the design shown passes: a blocking one, or any for a lighter design.
%   Then other designs are settled in the same way: those that a round weighed, that were lighter there than
%   the settled one and whose teeth hold, the lightest first. "Hesapla" takes one, and only one that would
%   be more than WORTH lighter if it got heavier by the same share as the design of its round. A run that
%   asks for the complete proof (S.goal_proof) takes all of them. Each finds its own needs and materials. The lightest
%   that holds is res.
%   res.R.sized.teeth then has the cause 'hot_mass', with the mass of the first design before and
%   after its settling (value and limit) [kg], the first design settled and the one taken (from and to,
%   as gbd.size.otherTeeth has them); or 'hot_own' when it is the same design with its own needs, value
%   and limit being its mass before and now. Neither is proven to be the lightest: the search compared its
%   designs without the temperatures of each.
%   res.R.sized.hot has the masses of the first design before and after (from, to) [kg], tried, how
%   many others that were lighter before were settled, rest, how many were lighter before and were not tried, and taken, true
%   when another run is res. near is true when none of the rest would be more than WORTH lighter than
%   res if it got heavier by the same share as the design of its round. It is not there where the design got
%   no heavier and no other one looked lighter. A design found for a goal, under conditions or chosen by the
%   user is not replaced, and the other arrangements were not searched beside it.

[start, rounds] = deal(was.start, was.rounds);
if ~isempty(start.choice) || ~isempty(start.goal)
    return
end
WORTH = gbd.calc.shared.leastGain();        % a difference that the estimates of an early design do not tell
[MOST, enough] = deal(1, 1 - WORTH);
if isfield(start.params, 'goal_proof') && strcmp(char(start.params.goal_proof), 'complete')
    [MOST, enough] = deal(Inf);
end
now = gbd.arch.massOf(res.R.best);
from = gbd.arch.massOf(start.R.best);
last = rounds{end};
others = theOthers(last, res, now);
looks = now > from || any([others.mass] < now);     % whether another design may be the lightest now
[shown, itself] = nameOf(last);
[best, own, tried, faults] = deal(res, false, 0, {});
[rows, names] = deal(struct(), {});         % what became of each arrangement, and the designs settled for it
grown = now / was.cold;                     % how much heavier its temperatures made the design shown
if ~strcmp(last.arch, res.arch)             % the design of the search was given up (gbd.size.otherTeeth)
    rows.(last.arch) = {[], outWords(res.R.sized.teeth, res.R.sized.teeth.from.mass, 'size_out_rest_teeth')};
end
if ~isempty(was.alone) && strcmp(shown, nameOf(res)) && isLess(run(itself, 'LeastBore', was.alone), min(enough, 1))
    r = settled(itself, 'size_round_own');
    own = isLighter(r);
    if own
        best = r;
    end
end
for c = others
    m = gbd.arch.massOf(best.R.best);
    name = nameOf(last, c.code, c.R.best);
    same = strcmp(c.code, res.arch);        % the design of its own search, where the one shown is another
    if same && (c.mass >= m || c.mass * grown >= enough * m || strcmp(name, nameOf(res)))
        continue                            % not lighter, or not by enough, as with the other designs below
    end
    tried = tried + (c.mass < m);
    r = arrangement(c, m, same);
    names{end + 1} = name; %#ok<AGROW>
    [less, why] = deal(isLess(r), {});
    if less || ~same
        why = whyOut(r, less);
    end
    if less && isempty(why)
        take(r);
    elseif ~same
        rows.(c.code) = {r, why};
    end
end
extra = tried;
D = struct('mass', {}, 'hot', {});
if looks
    D = weighed(rounds, now, [{shown, nameOf(res)}, was.compared, names]);
end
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
        take(r);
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
if ~isempty(fieldnames(rows))
    res = withRows(res, rows);
end
res = rankedAgain(res, start.mode);
if looks
    res.R.sized.hot = struct('from', from, 'to', now, 'tried', tried, 'rest', numel(left), 'taken', taken);
    if isfinite(MOST)
        res.R.sized.hot.near = all([left.hot] >= enough * gbd.arch.massOf(best.R.best));
    end
    if tried > 0 || taken || ~isempty(left)
        res = gbd.size.withRunning(res);    % nothing is calculated again: its step says it
    end
end

    function take(r)
        % r is the design to show. The one before it stays as the design of its arrangement.
        rows.(best.arch) = {best, {}};
        [best, own] = deal(r, false);
    end

    function r = settled(choice, why)
        % the design choice, settled by itself; r.ok is false where it gets no lighter than best
        progress(why, NaN, NaN);
        r = run(choice);
        if r.ok
            r = gbd.size.settle(inPlaceOf(r, last), progress, [options, {'Below', gbd.arch.massOf(best.R.best)}]);
        end
    end

    function r = arrangement(c, m, same)
        % the arrangement of the candidate c with the design that its search found, settled with the needs and
        % materials of its own. r.ok is false where it has no design at its temperatures. The arrangement shown
        % (same) has its row already: r.ok is false too where this design gets no lighter than m [kg]
        said = {'size_round_others', 'size_round_lighter'};
        progress(said{1 + (c.mass < m)}, NaN, NaN);
        [~, choice] = nameOf(last, c.code, c.R.best);
        if isfield(c.R.in, 'variants')
            keep = struct('arch', c.code, 'choice', choice, 'candidates', last.candidates, 'same', true);
            r = toldRun(start.params, [{'Keep', keep}, options], progress);
        else                                % its search kept no designs
            r = inPlaceOf(run(choice), last);
        end
        if r.ok
            below = Inf;
            if same
                below = m;
            end
            r = gbd.size.settle(r, progress, [options, {'Below', below}]);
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
        tf = isLess(r) && isempty(whyOut(r, true));
    end

    function why = whyOut(r, all)
        % Why the settled design of the run r does not hold, {tr, en}; {} when it does. all: each of the short
        % checks counts, not the blocking ones alone.
        if ~r.ok
            why = noDesign(r);
            return
        end
        m = gbd.arch.massOf(r.R.best);
        f = gbd.size.toothFault(r);
        if isempty(f)
            f = planetFault(r);
        end
        if ~isempty(f)
            why = outWords(f, m, 'size_out_rest');
            return
        end
        why = {};
        bad = failed(r);
        if ~isempty(bad) && isempty(faults)
            faults = [{''}, {failed(res).id}];
        end
        bad = bad(~ismember({bad.id}, faults) & (all | [bad.blocking]));
        if ~isempty(bad)
            why = outWords(bad(1), m, 'size_out_rest');
        end
    end
end

function C = theOthers(r, res, now)
% The candidates to settle beside res, the lightest first: the other arrangements for which the run r has a
% design that was not settled yet, and that of res itself where r shows another arrangement and its
% search found a design for this one lighter than now [kg].
C = reshape(r.candidates(strcmp({r.candidates.status}, 'ranked')), 1, []);
if isempty(C)
    return
end
same = strcmp({C.code}, res.arch);
C = C(~strcmp({C.code}, r.arch) & (~same | [C.mass] < now));
if ~isempty(C)
    C = C(arrayfun(@(c) isfield(c.R, 'sized') && ~isfield(c.R.sized, 'grades'), C));
    [~, order] = sort([C.mass]);
    C = C(order);
end
end

function why = outWords(f, kg, rest)
% Why a design of kg [kg] leaves the list, {tr, en}: f is what its teeth or its planet bearing do not
% withstand (cause, value, limit) or a check that it fails (gbd.audit.row). rest is the sentence that
% says which heavier designs of the arrangement were not looked at.
why = gbd.calc.shared.say('size_out_mass', gbd.calc.shared.short(kg));
if ~isfield(f, 'name_tr')
    t = gbd.calc.shared.say(['size_out_' f.cause], gbd.calc.shared.short(f.value, f.limit), gbd.calc.shared.short(f.limit));
else
    t = gbd.calc.shared.say('size_out_check', {f.name_tr, f.name_en});
    t = strtrim(strcat(t, {' '}, {char(f.reason_tr), char(f.reason_en)}));
end
rest = gbd.calc.shared.say(rest);
why = {strjoin({why{1}, t{1}, rest{1}}, ' '), strjoin({why{2}, t{2}, rest{2}}, ' ')};
end

function why = noDesign(r)
% Why the arrangement of the run r has no design any more at its temperatures, {tr, en}.
why = gbd.calc.shared.say('size_out_none');
t = regexprep({char(r.message), char(r.message_en)}, ['^' r.arch ': '], '');
why = strtrim(strcat(why, {' '}, t));
end

function res = withRows(res, rows)
% res with what became of the other arrangements: {run, {}} for the settled design of one, {.., {tr, en}}
% for one that does not hold.
for f = setdiff(fieldnames(rows), {res.arch}, 'stable')'
    [r, why] = rows.(f{1}){:};
    k = strcmp({res.candidates.code}, f{1});
    if isempty(why)
        c = r.candidates(strcmp({r.candidates.code}, f{1}));
        [c.R, c.mass, c.status] = deal(r.R, gbd.arch.massOf(r.R.best), 'ranked');
        c.R.sized.grades = gradesOf(r);
    else
        c = res.candidates(k);
        [c.R, c.mass, c.status, c.reason_tr, c.reason_en] = deal([], NaN, 'failed', why{:});
    end
    c.rank = NaN;
    res.candidates(k) = c;
end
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
f = reshape(A(strcmp({A.state}, 'fail')), 1, []);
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
