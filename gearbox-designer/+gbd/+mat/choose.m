function sel = choose(S, base)
%CHOOSE The materials of the main parts: the user's, or the best that keep every condition.
%   sel = gbd.mat.choose(S) for the values S of the registry has one field for each input
%   mat_... in S ('gear', 'ring', 'pin', 'shaft', 'carrier', 'housing', 'race'), a struct:
%     grade        the grade of gbd.mat.data('grades')
%     user         true when the input names it, false when the app chose it ('auto')
%     ok           whether it keeps every condition. A grade of the user that does not stays and
%                  has ok = false: it is never exchanged without a word. The app takes one only
%                  when no grade keeps them all: then that with the fewest broken conditions
%     treatment    the treatments the part needs with it (gbd.mat.data('treatments')), cellstr
%     reason_tr/en why it was taken
%     checks       its conditions (gbd.mat.conditions)
%     figure       its mass figure: the mass of the part that does the same work, against the
%                  lightest one the app may take (1 = the lightest)
%     flown        whether a document shows it in this part of a gearbox that flies
%     kg           the mass of all these parts with it [kg]; NaN before the first design
%     others       struct array, every other grade of gbd.mat.data('uses') for this part:
%                  grade, choose (whether the app may take it by itself), ok, flown, figure, kg,
%                  checks and why_tr/en, why it was not taken
%   Without such an input in S sel is struct().
%
%   The app chooses among the rows of uses with choose = 1. Those that break a condition, or
%   whose value for it nobody gives, are out. With S.mat_flown 'yes' only those that fly in
%   this kind of part come next; where none of them is left, the best of the others is taken and the
%   reason says so. The goal of the design (S.objective) orders the rest: 'cost' by the mass
%   figure times the cost rank of the library, 'overhaul' by the distance to the highest
%   temperature and then by the toughness, every other goal by the mass figure, since the
%   material changes neither efficiency nor noise. Masses less than SAME apart are equal (an
%   assumption: the masses are estimates). Of equal ones the one is taken whose conditions hold for
%   certain, or miss their limit by the least at worst (gbd.mat.conditions, sure), of rings then the
%   one that is not quenched, which leaves a thin ring true, then the cheaper, then the one with the
%   stronger proof (flown, tested, designed), then the lighter. A ring whose grade cannot get a layer as
%   deep as the load asks (S.mat_seen, making) gives way to the next grade before anybody changes the teeth.
%   S.mat_seen is what a design has shown (gbd.mat.review): the masses of the parts sized for each
%   grade, their temperatures, and the grades that cannot be made into them. Without it, before
%   the first design, the mass figures are estimates (gbd.mat.massFigure).
%   S.mat_held names the grades of a design that is built again (gbd.size.written), a struct by part. The app
%   takes them for its own choice where the input says 'auto'.
%   base: the inputs the shafts are tried with instead of rgb_inputs() (tests).

persistent kept
if nargin < 2
    base = [];
end
[U, stamp] = gbd.mat.data('uses');
for k = 1:numel(kept)
    if strcmp(kept(k).stamp, stamp) && isequaln(kept(k).S, S) && isequaln(kept(k).base, base)
        sel = kept(k).sel;
        return
    end
end
sel = struct();
for p = gbd.mat.inputs()
    if isfield(S, p.id) && ~isempty(S.(p.id))
        sel.(p.part) = one(p, U(U.component == p.part, :), S, base);
    end
end
kept = [struct('stamp', stamp, 'S', S, 'base', base, 'sel', sel), kept(1:min(end, 7))];
end

function s = one(p, U, S, base)
% The choice for the part p among its rows U of the library.
n = height(U);
SAME = 0.02;
c = repmat(struct('grade', '', 'choose', false, 'ok', false, 'usable', false, 'flown', false, 'figure', NaN, 'kg', NaN, 'checks', [], ...
    'why_tr', '', 'why_en', ''), 1, n);
G = gbd.mat.data('grades');
[cost, room, tough] = deal(NaN(1, n));
wish = strrep(char(S.(p.id)), '_', '-');
user = ~strcmp(wish, 'auto');
strict = isfield(S, 'mat_flown') && strcmp(S.mat_flown, 'yes');
seen = [];
if isfield(S, 'mat_seen') && isfield(S.mat_seen, p.part)
    seen = S.mat_seen.(p.part);
end
for k = 1:n
    id = char(U.grade(k));
    c(k).grade = id;
    c(k).choose = U.choose(k) == 1;
    c(k).usable = isempty(gbd.mat.missing(p.part, id));
    c(k).flown = U.status(k) == "flown";
    if ~isempty(seen)
        c(k).kg = max([seen.kg(strcmp(seen.grade, id)), NaN]);
    end
    if ~isnan(c(k).kg)
        c(k).figure = c(k).kg;
    elseif isempty(seen) && c(k).usable && (c(k).choose || strcmp(wish, id) || ~strcmp(p.part, 'shaft'))    % a shaft takes time
        c(k).figure = gbd.mat.massFigure(p.part, id, S, base);
    end
    c(k).checks = gbd.mat.conditions(p.part, id, S, c(k).figure);
    c(k).ok = c(k).usable && all([c(k).checks.pass]);
    cost(k) = G.cost(G.id == string(id));
    room(k) = c(k).checks(strcmp({c(k).checks.id}, 'temperature')).margin;
    tough(k) = gbd.mat.value(id, 'K1c', 20);
end
free = [c.choose] & [c.usable];
good = free & [c.ok];
group = 4 - free - good - (good & ([c.flown] | ~strict));       % 1: the app may take it
unit = min([c(group == min(group)).figure]);
for k = 1:n
    c(k).figure = c(k).figure / unit;
end
proof = arrayfun(@(s) find(["flown", "tested", "near", "designed", "maker", "assumed", "coupon"] == s), U.status).';
goal = '';
if isfield(S, 'objective')
    goal = char(S.objective);
end
figure = [c.figure];
figure(figure <= 1 + SAME & group == min(group)) = 1;
switch goal
    case 'cost'
        keys = [round(figure .* cost, 3); cost; proof];
    case 'overhaul'
        keys = [-round(room, 3); -max(tough, -1); figure];
    otherwise
        keys = [figure; cost; proof; [c.figure]];
end
broken = arrayfun(@(x) nnz(~[x.checks.pass]), c);
warp = double(strcmp(p.part, 'ring') & contains(U.treatment, "carburize")).';      % a thin ring distorts when quenched
keys = [keys(1, :); arrayfun(@doubt, c); warp; keys(2:end, :)];
[~, order] = sortrows([group; broken; keys].');
at = order(1);
if user
    at = find(strcmp({c.grade}, wish), 1);
elseif isfield(S, 'mat_held') && isfield(S.mat_held, p.part) && any(strcmp({c.grade}, S.mat_held.(p.part)))
    at = find(strcmp({c.grade}, S.mat_held.(p.part)), 1);
end
s = struct('grade', c(at).grade, 'user', user, 'ok', c(at).ok, 'flown', c(at).flown, 'kg', c(at).kg, ...
    'treatment', {cellstr(strtrim(split(U.treatment(at), ",")))}, 'reason_tr', '', 'reason_en', '', ...
    'checks', c(at).checks, 'figure', c(at).figure, 'others', []);
s.treatment = reshape(s.treatment(~cellfun(@isempty, s.treatment)), 1, []);
best = order(find(order ~= at & group(order).' == group(at) & good(at), 1));      % the best one beside it
r = reason(c, at, best, user, order(1), goal, keys, cost, warp);
if ~user && c(at).ok && strict && ~c(at).flown
    r = join2(gbd.calc.shared.say('materials_reason_none_flown'), r);
elseif ~user && c(at).ok && strict && any(good & ~[c.flown])
    r = join2(gbd.calc.shared.say('materials_reason_flown_only'), r);           % others hold too
end
why = {char(U.why_tr(at)), char(U.why_en(at))};
[t, own] = gbd.mat.proof(U(at, :));
if own                                                % the source does not name the alloy
    r = join2(r, t);
end
r = {strtrim([r{1} ' ' why{1}]), strtrim([r{2} ' ' why{2}])};
if strlength(U.against_tr(at)) > 0
    r = join2(r, gbd.calc.shared.say('materials_reason_against', {char(U.against_tr(at)), char(U.against_en(at))}));
end
if strcmp(p.part, 'housing') && ~user
    r = join2(r, gbd.calc.shared.say('materials_reason_estimate'));      % until its walls are sized by the loads
end
[s.reason_tr, s.reason_en] = deal(r{:});
for k = setdiff(1:n, at)
    t = whyNot(c(k), k, at, U(k, :), goal, keys, cost, warp, c(at), user, group(k) > group(at));
    [c(k).why_tr, c(k).why_en] = deal(t{:});
end
s.others = rmfield(c(setdiff(1:n, at)), 'usable');
end

function t = reason(c, at, best, user, auto, goal, keys, cost, warp)
% Why the grade at was taken: a sentence in both languages.
say = @gbd.calc.shared.say;
if user
    t = say('materials_reason_user');
    if ~c(at).ok
        t = join2(t, say('materials_reason_broken', broken(c(at).checks)));
    elseif auto ~= at
        t = join2(t, say('materials_reason_other', nameOf(c(auto).grade)));
    end
elseif ~c(at).ok
    t = say('materials_reason_none', broken(c(at).checks));
elseif isempty(best)
    t = say('materials_reason_only');
elseif keys(1, at) < keys(1, best)
    switch goal
        case 'cost'
            t = say('materials_reason_cheapest');
        case 'overhaul'
            t = say('materials_reason_cool');
        otherwise
            t = say('materials_reason_lightest', nameOf(c(best).grade), percent(c(best).figure / c(at).figure));
    end
elseif doubt(c(at)) < doubt(c(best))
    key = {'materials_reason_sure', 'materials_reason_surer'};
    t = say(key{1 + (doubt(c(at)) > 0)}, nameOf(c(best).grade), unsure(c(best).checks));
elseif warp(at) < warp(best)
    t = say('materials_reason_straight', nameOf(c(best).grade));
elseif strcmp(goal, 'overhaul')
    t = say('materials_reason_tough');
elseif cost(at) < cost(best)
    t = say('materials_reason_equal');
else
    t = say('materials_reason_proof');
end
if ~user && c(at).ok && doubt(c(at)) > 0
    t = join2(t, say('materials_reason_unsure', unsure(c(at).checks)));
end
end

function t = whyNot(c, k, at, row, goal, keys, cost, warp, taken, user, behind)
% Why a grade was not taken: a sentence or two in both languages. behind: the one taken flies in such a
% part and this one does not, and the user wants only materials that do.
say = @gbd.calc.shared.say;
against = {char(row.against_tr), char(row.against_en)};
if ~c.usable
    lost = cellfun(@(p) say(['materials_lost_' p]), gbd.mat.missing(char(row.component), c.grade), 'UniformOutput', false);
    lost = cellfun(@(j) strjoin(cellfun(@(x) x{j}, lost, 'UniformOutput', false), ', '), {1, 2}, 'UniformOutput', false);
    t = join2(say('materials_not_known', lost), against);
elseif ~c.ok
    t = join2(say('materials_not_ok', broken(c.checks)), against);
elseif user
    t = join2(say('materials_not_user'), against);
elseif ~c.choose
    t = join2(say('materials_not_auto', gbd.mat.proof(row)), against);
elseif behind
    t = join2(gbd.mat.proof(row), saving(c, taken));
elseif keys(1, k) > keys(1, at)
    switch goal
        case 'cost'
            t = say('materials_not_cheap');
        case 'overhaul'
            t = say('materials_not_cool');
        otherwise
            t = say('materials_not_light', percent(c.figure / taken.figure));
    end
elseif doubt(c) > doubt(taken)
    t = say('materials_not_sure', unsure(c.checks));
elseif warp(k) > warp(at)
    t = say('materials_not_straight');
elseif strcmp(goal, 'overhaul')
    t = say('materials_not_tough');
elseif cost(k) > cost(at)
    t = say('materials_not_equal');
else
    t = say('materials_not_proof');
end
end

function t = saving(c, taken)
% How much lighter the parts would be with c than with the one taken, in both languages.
t = {'', ''};
less = taken.kg - c.kg;
if less > 0
    t = gbd.calc.shared.say('materials_saves_kg', round(less, 2, 'significant'), percent(1 + less / taken.kg));
elseif isnan(less) && c.figure < taken.figure
    t = gbd.calc.shared.say('materials_saves', percent(2 - c.figure / taken.figure));
end
end

function x = doubt(c)
% How far the conditions that hold, but not for certain, can miss their limit: the largest share, 0 for none.
at = [c.checks.pass] & ~[c.checks.sure];
x = round(max([0, -[c.checks(at).margin]]), 2);
end

function t = unsure(checks)
% The conditions that hold, but not for certain, in one list in both languages.
bad = checks([checks.pass] & ~[checks.sure]);
t = {strjoin({bad.text_tr}, '. '), strjoin({bad.text_en}, '. ')};
end

function t = broken(checks)
% The conditions a grade breaks, in one list in both languages.
bad = checks(~[checks.pass]);
t = {strjoin({bad.text_tr}, '. '), strjoin({bad.text_en}, '. ')};
end

function x = percent(ratio)
% How much heavier, in percent, two figures.
x = round(100 * (ratio - 1), 2, 'significant');
end

function t = nameOf(id)
% The name of a grade in both languages.
G = gbd.mat.data('grades');
k = G.id == string(id);
t = {char(G.name_tr(k)), char(G.name_en(k))};
end

function t = join2(a, b)
t = strtrim(strcat(a, {' '}, b));
end
