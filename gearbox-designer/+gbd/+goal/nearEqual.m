function [N, T] = nearEqual(res, progress)
%NEAREQUAL The designs that are practically as light as the lightest one, side by side.
%   N = gbd.goal.nearEqual(res) for a gbd.run result reads the designs its search found (res.near,
%   gbd.goal.near, which says which ones and why within 3 %) and works out what one chooses between
%   them by. That takes some seconds, so the app does it at the end of its calculation and keeps it in
%   the result (gbd.goal.withNear), which is then read here (gbd.goal.hasNear).
%   [N, T] = gbd.goal.nearEqual(res, progress) gives what is kept as well ([] without rows) and calls
%   progress('near_table', k, NaN) for the design k that is judged, and again before each row is filled.
%   Nothing is searched. A design that does not hold is not equal to one that does: it is left
%   out and counted, and the 3 % are above the lightest one that holds. N has the fields
%     rows       struct array from light to heavy, a design each, at most five and the one res shows:
%                  arch, name {tr, en} (its arrangement in short), teeth and modules {tr, en},
%                  choice     the design for gbd.run (gbd.arch.choice)
%                  is_shown   whether res shows it
%                  mass, pct  the mass of its drawn parts [kg] and how much heavier it is than the lightest one [%]
%                  efficiency at the maximum continuous power [%] (gbd.goal.measures)
%                  life       the shortest life of its bearings [h], see below; state is 'edge' where
%                             it is so near to the life asked for that the temperatures of the design
%                             itself can decide otherwise, and 'short' for a design shown that does not last
%                  parts      how many pieces its parts list has, the bought ones too (gbd.cad.bom)
%                  margin     how many times the torque can grow until a check of its gears or
%                             planet bearings fails (gbd.goal.reserve)
%                each of the last four a struct with value, of {tr, en} (what the value belongs to,
%                '' for all of the design), why {tr, en} (why value is NaN) and state
%     limit_pct  the limit of the list [%]
%     asked      the bearing life asked for [h]
%     short      how many designs were left out because of their life: planet, a planet bearing does not
%                last; place, the catalogue has no bearing that does for one place of a shaft; steel,
%                its teeth do not hold with the materials that the temperatures ask for;
%                checks, those left out because of another check: struct array with id, the criterion of
%                the full check (gbd.audit.criteria), and n, how many designs fail it
%     warm       whether the lives are those at the running temperatures of the design shown
%     more       how many designs within the limit are neither in rows nor left out
%     open       how many more sets of teeth the search saw within it by its estimate and did not weigh
%     settled    the mass of the design shown with its running temperatures [kg]; NaN when it has none
%     moved      whether a lighter design of the list was passed over for the one shown because of the
%                running temperatures (gbd.size.settle)
%     left       the row of the design that the app settled first and left for the one shown, and the
%                mass [kg] it got with its running temperatures; empty when no row is that design
%     why        {tr, en}, why there are no rows
%   Mass, efficiency, parts and reserve are those of the design before its running temperatures are
%   known, with the shafts it needs then: one basis for all rows.
%
%   The life decides about a design, so it is judged at running temperature, as in the design shown. A
%   planet bearing is part of its gear: a life too short there is a fault of the design. In a place of a
%   shaft a larger catalogue bearing can cure it, as gbd.size.settle does (gbd.size.leastBore), so the
%   life is that of the bearing taken in the end. The design shown is judged as it is. The temperatures
%   of another one cost up to ten seconds, so they are estimated from those (gbd.size.atHeatOf).
%   With the same temperatures each design that lasts goes through the short check (gbd.audit.run) once. It
%   is left out for a blocking criterion that it fails and the design shown passes. The bearings of the
%   shafts are judged by their life alone, as above, and the bore of the oil lines is the same for every design.
%   Where the temperatures gave the settled design of its arrangement other materials than those of the
%   search, its teeth are calculated again with these for the check; steel counts it when they do not hold.

MOST = 5;
if nargin < 2 || isempty(progress)
    progress = @(varargin) [];
end
T = [];

N = struct('rows', noRows(), 'limit_pct', NaN, 'asked', NaN, 'short', shortOf({}), 'warm', false, ...
    'more', 0, 'open', 0, 'settled', NaN, 'moved', false, 'left', struct('row', {}, 'mass', {}), 'why', {{'', ''}});
if isempty(res) || ~res.ok || isempty(res.R) || isempty(res.R.best)
    N.why = gbd.calc.shared.say('near_no_design');
    return
end
if ~isfield(res, 'near') || isempty(res.near)
    N.why = gbd.calc.shared.say('near_not_kept');
    return
end
if isempty(res.near.designs)
    N.why = gbd.calc.shared.say('near_not_weighed');
    return
end
K = res.near;
D = K.designs;
own = D([D.extra]);                         % one row for a set of teeth: the shown design's own widths
D = D([D.extra] | ~arrayfun(@(d) any(strcmp(d.name, {own.name})), D));
shown = gbd.arch.choice(res, res.R.best, 'mass');
sized = struct('running', [], 'teeth', []);
if isfield(res.R, 'sized')
    for f = intersect(fieldnames(sized), fieldnames(res.R.sized))'
        sized.(f{1}) = res.R.sized.(f{1});
    end
end
if gbd.goal.hasNear(res)
    T = K.table;
else
    T = struct('of', {nearKey(res)}, 'rows', [], 'short', [], 'more', []);
    [T.rows, T.short, T.more] = gbd.calc.shared.ofDesign('near_equal', res, ...
        @(res) table_(res, D, shown, K, MOST, progress), {{D.choice}, [D.mass]});
end
[N.rows, N.short, more] = deal(T.rows, T.short, T.more);
N.limit_pct = K.limit_pct;
N.asked = res.R.in.L10_req;
N.warm = ~isempty(sized.running);
N.more = more + numel(setdiff(K.rest, {K.designs.name}));
N.open = K.open;
if ~isempty(sized.running)
    N.settled = gbd.arch.massOf(res.R.best);
end
asked = strcmp(res.mode, 'chosen') || (isfield(res, 'goal') && ~isempty(res.goal));
N.moved = ~N.rows(1).is_shown && ~isempty(sized.running) && (~asked || ~isempty(sized.teeth));
if ~isempty(sized.teeth) && strcmp(sized.teeth.cause, 'hot_mass')
    k = find(arrayfun(@(r) isSame(r.choice, sized.teeth.from), N.rows), 1);
    if ~isempty(k)
        N.left = struct('row', k, 'mass', sized.teeth.limit);
    end
end
end

function [R, short, more] = table_(res, D, shown, K, most, progress)
% The rows of the designs D of the list K, by their mass, how many within the limit do not last, and how many
% more lie within it. The lightest one of each arrangement and planet count that lasts comes first, then the
% next ones by their mass: no more designs are judged than the table needs.
[life, q] = deal(cell(1, numel(D)));
said = 1;
progress('near_table', said, NaN);
S = res.params;
[held, push] = gbd.agb.heldByBox(res);
if held
    S.box_push = push;                      % as in gbd.run: the box bends the propeller shaft too
end
for k = find([D.extra])                     % not weighed by the search
    q{k} = builtAgain(S, D(k), K.inputs);
    if q{k}.ok
        D(k).mass = gbd.arch.massOf(q{k}.R.best);
    end
end
[~, order] = sort([D.mass]);                % one without a mass comes last
[D, q] = deal(D(order), q(order));
own = arrayfun(@(d) isSame(d.choice, shown), D);
[open, fault] = deal(~own, repmat({''}, 1, numel(D)));
warm = isfield(res.R, 'sized') && isfield(res.R.sized, 'running') && ~isempty(res.R.sized.running);
asked = {};                                 % the checks that leave a design out
if warm
    asked = gbd.audit.criteria([]);
    asked = {asked([asked.blocking] & strcmp({asked.tier}, 'fast')).id};
    asked = asked(~ismember(asked, {'bearing_life', 'bearing_choice', 'oil_lines'}));
end
taken = own;                                % the design shown has its row whatever its life is
for k = find(own)
    [life{k}, fault{k}] = lifeOf(res, warm);
end
while nnz(taken) < most
    lasts = taken & strcmp(fault, '');
    in = open & [D.mass] <= mostOf(D, lasts);
    k = [find(in & ~ismember({D.group}, {D(lasts).group}), 1), find(in, 1)];
    if isempty(k)
        break
    end
    k = k(1);
    open(k) = false;
    said = said + 1;
    progress('near_table', said, NaN);
    if isempty(q{k})
        q{k} = designOf(S, D(k));
    end
    [life{k}, fault{k}, asked] = judged(q{k}, res, asked, @(q) withMaterials(q, S, D(k), res));
    taken(k) = isempty(fault{k});
end
in = [D.mass] <= mostOf(D, taken & strcmp(fault, ''));
short = shortOf(fault(in & ~own));
more = nnz(in & open);
R = noRows();
for k = find(own | (taken & in))
    progress('near_table', said, NaN);
    if isempty(q{k})
        q{k} = designOf(S, D(k));
    end
    R(end + 1) = measured(q{k}, D(k), life{k}); %#ok<AGROW>
    R(end).is_shown = own(k);
end
base = min([R(~strcmp(cellfun(@(x) x.state, {R.life}, 'UniformOutput', false), 'short')).mass]);
if isempty(base)
    base = min([R.mass]);
end
pct = num2cell(100 * ([R.mass] / base - 1));
[R.pct] = pct{:};

    function m = mostOf(D, k)
        % The largest mass within the limit, above the lightest of the designs k; Inf without one.
        m = (1 + K.limit_pct / 100) * min([D(k).mass, Inf]);
    end
end

function q = designOf(S, d)
% The design d of the list as a result, with the shafts it needs.
st = [];
if isfield(d.L, 'stage')
    st = d.L.stage;
end
q = gbd.size.candidate(d.arch, S, d.in, d.L, st);
end

function q = builtAgain(S, d, inputs)
% The design d that res shows, before its running temperatures were known, as a result: its teeth at the
% modules and the widths of its choice with the inputs of the search, as gbd.run builds a chosen design, but
% without the steps of its trace, which take seconds. ok is false for one that fails a condition then.
q = struct('ok', false);
if ~isfield(inputs, d.arch)
    return
end
q = withTeeth(S, d, inputs.(d.arch));
if ~q.ok
    return
end
try
    q.R.best.mass.drawn = gbd.cad.designMass(q, gbd.cad.partPlan(q, struct('weigh', true))).drawn;
catch err                                   % its mass is then the estimate
    if ~startsWith(err.identifier, 'gbd:cad:')
        rethrow(err)
    end
end
end

function q = withTeeth(S, d, in)
% The teeth of the design d at the modules and the widths of its choice with the sizing inputs in, as a
% result. ok is false for one that fails a condition.
q = struct('ok', false);
in.stage = d.choice.stage;
if strcmp(d.arch, 'M2')
    t = struct('t1', d.L.t1, 't2', d.L.t2);
else
    t = d.L.t;
end
a = gbd.arch.byCode(gbd.arch.catalog(), d.arch);
L = gbd.arch.select.chosenDesign(a.build, in, t, a.points(in, t), S.offset_min_mm);
if isempty(L)
    return
end
q = gbd.size.candidate(d.arch, S, in, L);
end

function r = measured(q, d, life)
% The row of the design d of the list, q its result.
L = d.L;
value = @tried;
if ~q.ok                                    % what is chosen may be out of date
    value = @(f) none(gbd.calc.shared.say('near_not_calculated'));
else
    L = q.R.best;
end
x = gbd.arch.byCode(gbd.arch.catalog(), d.arch);
w = {x.describe(L, 'tr'), x.describe(L, 'en')};
r = struct('arch', d.arch, 'name', {{w{1}.short, w{2}.short}}, 'teeth', {{w{1}.teeth, w{2}.teeth}}, ...
    'modules', {{w{1}.modules, w{2}.modules}}, 'choice', d.choice, 'is_shown', false, 'mass', d.mass, 'pct', NaN, ...
    'efficiency', value(@() efficiencyOf(q)), 'life', life, 'parts', value(@() partsOf(q)), ...
    'margin', value(@() marginOf(q)));
end

function v = tried(f)
% The value f gives; one of another kind of design, which a calculation refuses, stays empty.
try
    v = f();
catch err
    if ~startsWith(err.identifier, 'gbd:')
        rethrow(err)
    end
    v = none(gbd.calc.shared.say('near_not_calculated'));
end
end

function v = efficiencyOf(q)
m = gbd.goal.measures(q, {'efficiency'}).efficiency;
if isnan(m.value)
    v = none({m.note_tr, m.note_en});
else
    v = one(100 - m.value, {'', ''});
end
end

function [v, fault, asked] = judged(q, res, asked, settled)
% The life of a design beside the one shown, with an estimate of its running temperatures
% (gbd.size.atHeatOf); empty for one a calculation refuses. fault is what fails: of lifeOf, or the first of the
% checks asked, for which settled(q) is the design with its final materials. Those that the design shown
% fails too are no reason to leave another one out: asked comes back without them.
fault = '';
try
    if q.ok
        q = gbd.size.atHeatOf(q, res);
    end
    [v, fault] = lifeOf(q, false);
    if q.ok && isempty(fault) && ~isempty(asked)
        q = settled(q);
        if ~q.ok
            fault = 'steel';
        end
    end
    while q.ok && isempty(fault) && ~isempty(asked)
        bad = failsOf(q, asked, true);
        if isempty(bad)
            break
        end
        both = failsOf(res, bad, false);
        asked = asked(~ismember(asked, both));
        bad = bad(~ismember(bad, both));
        if ~isempty(bad)
            fault = bad{1};
        end
    end
catch err
    if ~startsWith(err.identifier, 'gbd:')
        rethrow(err)
    end
    v = none(gbd.calc.shared.say('near_not_calculated'));
end
end

function p = withMaterials(q, S, d, res)
% The design q, d of the list, at its temperatures with the materials that its arrangement has now that the
% temperatures are known. ok is false when its teeth do not hold with them.
p = q;
in = [];
if strcmp(d.arch, res.arch)
    in = res.R.in;
else
    c = res.candidates(strcmp({res.candidates.code}, d.arch));
    if ~isempty(c) && isstruct(c.R) && isfield(c.R, 'sized') && isfield(c.R.sized, 'grades')
        in = c.R.in;                        % settled beside the design shown
    end
end
if ~isfield(in, 'mat') || (isfield(d.in, 'mat') && isequal(in.mat, d.in.mat))
    return
end
p = withTeeth(S, d, in);
if p.ok
    p.R.sized = q.R.sized;
end
end

function ids = failsOf(q, asked, stop)
% Those of the checks asked that the design of q fails as it stands, with stop only the first of them.
A = gbd.audit.run(q, struct('heat', false, 'only', {asked}, 'stop', stop)).rows;
ids = {A(strcmp({A.state}, 'fail') & [A.blocking]).id};
end

function s = shortOf(fault)
% How many designs were left out, by what they fail (fault, a cell of what judged says).
of = setdiff(fault, {'', 'planet', 'place', 'steel'}, 'stable');
s = struct('planet', nnz(strcmp(fault, 'planet')), 'place', nnz(strcmp(fault, 'place')), ...
    'steel', nnz(strcmp(fault, 'steel')), ...
    'checks', struct('id', of, 'n', cellfun(@(id) nnz(strcmp(fault, id)), of, 'UniformOutput', false)));
end

function [low, high] = borders()
% Between these times the life asked for the life of a planet bearing says nothing certain. In fifteen
% designs of five engines of the library the estimate (gbd.size.atHeatOf) gave 2 % less to 6 % more than
% the calculation of the design itself (gbd.size.withRunning) where it had to decide.
[low, high] = deal(0.97, 1.07);
end

function [v, fault] = lifeOf(q, own)
% The shortest life of the bearings of q, the settled design shown itself (own) or another one, and what
% fails: 'planet', 'place' (a place of a shaft without a bearing), '' when all last.
[v, fault] = deal(none(gbd.calc.shared.say('near_life_none')), '');
if ~q.ok
    v = none(gbd.calc.shared.say('near_not_calculated'));
    return
end
[low, high] = deal(1);
guessed = ~own && isfield(q.R, 'sized') && isfield(q.R.sized, 'running') && ~isempty(q.R.sized.running);
if guessed
    [low, high] = borders();
end
A = gbd.arch.parts(q);
[h, edge] = deal(Inf, false);
for p = gbd.size.planetLives(q)
    has = p.life(1) / p.life(2);
    if has < low
        fault = 'planet';
    end
    edge = edge || (has >= low && has < high);
    if p.life(1) < h
        h = p.life(1);
        of = gbd.calc.shared.say('maint_part_planet_roller', erase(p.key, 'stage'));
    end
end
B = gbd.calc.bearing.designSets(q);
for k = 1:numel(A.bearings)
    b = B(k).values;
    [d, life, now] = gbd.size.leastBore(b, b.d_mm, q.R.in);
    if isnan(d) || (own && d > b.d_mm)      % the design shown has the shafts it has
        life = now;
        if isempty(fault)
            fault = 'place';
        end
    end
    if life < h
        [h, of] = deal(life, {B(k).label_tr, B(k).label_en});
    end
end
if isfinite(h)
    v = one(h, of);
end
if ~isempty(fault)
    v.state = 'short';
elseif edge
    v.state = 'edge';
end
end

function v = partsOf(q)
% As the parts list counts them: every part of the CAD plan and the bought hardware beside it.
try
    P = gbd.cad.partPlan(q, struct('weigh', true));
catch err
    if ~startsWith(err.identifier, 'gbd:cad:')
        rethrow(err)
    end
    v = none(gbd.calc.shared.say('near_parts_undrawn'));
    return
end
v = one(sum([P.parts.qty]) + sum([P.layout.hardware.qty]), {'', ''});
end

function v = marginOf(q)
m = gbd.goal.measures(q, {'margin'}).margin;
if isempty(m.items) || ~isfinite(m.value)
    v = none(gbd.calc.shared.say('near_not_calculated'));
else
    v = one(m.value, {m.items(1).name_tr, m.items(1).name_en});
end
end

function v = one(value, of)
v = struct('value', value, 'of', {of}, 'why', {{'', ''}}, 'state', '');
end

function v = none(why)
v = struct('value', NaN, 'of', {{'', ''}}, 'why', {why}, 'state', '');
end

function tf = isSame(a, b)
of = @(c) jsonencode({c.arch, c.teeth, [c.stage.mn], [c.stage.psi]});
tf = strcmp(of(a), of(b));
end

function R = noRows()
R = struct('arch', {}, 'name', {}, 'teeth', {}, 'modules', {}, 'choice', {}, 'is_shown', {}, 'mass', {}, 'pct', {}, ...
    'efficiency', {}, 'life', {}, 'parts', {}, 'margin', {});
end
