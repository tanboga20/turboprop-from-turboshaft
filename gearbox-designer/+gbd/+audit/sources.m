function S = sources()
%SOURCES The calculations behind the full check, the cheap ones first.
%   S = gbd.audit.sources() is a 1xK struct array with the fields
%     id                 id of the tool (gbd.tools.catalog)
%     title_tr, title_en   its title
%     tier               'fast' (seconds) or 'final' (finite elements, temperatures)
%     there              the app has it
%     uses               of the full check itself: per check of its own the tool it reads
%     run                [x, C, n] = f(C): its checks x (gbd.audit.result), the context with
%                        what later calculations read, and the number of input sets. An error
%                        it raises is for gbd.audit.run
%   C has the fields
%     res        the design (gbd.run)
%     tier       tier of the check, 'fast' or 'final'
%     slopes     slopes of the meshes of another design (gbd.audit.run)
%     runs       the calculations so far, by tool id with '_' for '.': struct array of set,
%                in, out
%     bearings   the bearings chosen (gbd.cad.bearingSelections)
%     more       what else was found: plan, heat, slopes, K
%     failed     the reasons {tr, en} of the calculations that stopped, by tool id with '_'
%
%   A calculator is called as its page calls it: the input sets it takes from the design, over
%   the values the page opens with. What does not fit a design is left out here:
%     - the mesh of planets and ring is that of the page on the planetary stage, which has the
%       ring as it is made, with shortened teeth;
%     - a plain planet bearing is judged only in a design that has one, the life and the
%       static safety of rollers only in one that does not;
%     - the quick check takes three checks of the temperature page from the temperatures the design
%       was sized with (gbd.size.withRunning); the detailed check calculates that page;
%     - the seat of a planet as that of a bearing with rings of its own is a trial of the page;
%     - the strains of the warm housing are calculated by the second method too, which the page
%       leaves to the user, because the criteria trust them only when the two agree;
%     - a gear on a plain seat can take a key or a spline: the better of the two counts;
%     - the torsional results with the turbine of the T700 in another engine are shown and
%       not judged.

persistent kept
if ~isempty(kept)
    S = kept;
    return
end
E = {
    'calc.gearpair',         'fast'
    'calc.planetary',        'fast'
    'calc.shaft',            'fast'
    'calc.efficiency',       'fast'
    'calc.lube',             'fast'
    'calc.plainbearing',     'fast'
    'calc.stack',            'fast'
    'calc.fits',             'fast'
    'calc.film',             'fast'
    'advanced.torsion',      'fast'
    'calc.shafthub',         'fast'
    'calc.bearing',          'fast'
    'calc.special',          'fast'
    'cad.parts',             'fast'
    'calc.bolt',             'fast'
    'production.heat',       'fast'
    'production.dfm',        'fast'
    'calc.thermal',          'fast'
    'advanced.carrierfea',   'final'
    'advanced.toothfea',     'final'
    'advanced.housingtherm', 'final'
    'advanced.housingfea',   'final'
    'design.agb',            'final'
    'design.audit',          'fast'
    };
tools = gbd.tools.catalog('All');
listed = gbd.tools.catalog();
S = struct('id', E(:, 1), 'title_tr', '', 'title_en', '', 'tier', E(:, 2), 'there', true, 'uses', [], 'run', []);
for j = 1:numel(S)
    e = tools(strcmp({tools.id}, S(j).id));
    [S(j).title_tr, S(j).title_en] = deal(e.title_tr, e.title_en);
    switch S(j).id
        case 'cad.parts'
            S(j).run = @planChecks;
        case 'production.dfm'
            S(j).run = @dfmChecks;
        case 'calc.thermal'
            S(j).there = any(strcmp({listed.id}, S(j).id));
            S(j).run = @(C) thermalChecks(C, e);
        case 'design.agb'
            S(j).run = @accessoryChecks;
        case 'design.audit'
            S(j).uses = struct('overhaul', 'calc.bearing', 'efficiency', 'calc.efficiency', 'shaft_slope', ...
                'calc.shaft', 'prop_whirl', 'calc.shaft', 'prop_whirl_back', 'calc.shaft', 'gear_modes', 'calc.bearing', ...
                'teeth_tilted', 'advanced.housingfea', ...
                'housing_vibration', 'advanced.housingfea', 'mesh_vibration', 'advanced.housingfea');
            uses = S(j).uses;
            S(j).run = @(C) ownChecks(C, uses);
        otherwise
            S(j).there = any(strcmp({listed.id}, S(j).id));
            S(j).run = @(C) calculator(C, e);
    end
end
S = reshape(S, 1, []);
kept = S;
end

% ---------------------------------------------------------------- a calculator

function [x, C, n] = calculator(C, e)
% Every input set the calculator of the catalog entry e takes from the design.
x = gbd.audit.result();
n = 0;
plain = gbd.arch.stage.isPlain(C.res.params);
if strcmp(e.id, 'calc.plainbearing') && ~plain
    return
end
D = e.calc();
if isempty(D.fromDesign)
    return
end
if strcmp(e.id, 'calc.special') && ~strcmp(C.tier, 'final')
    sets = gbd.calc.special.designSets(C.res, false);       % the run without oil: for the detailed check
else
    sets = reshape(D.fromDesign(C.res), 1, []);
end
if strcmp(e.id, 'calc.fits')
    sets = sets(1:min(end, numel(gbd.arch.parts(C.res).bearings)));
end
if strcmp(e.id, 'calc.gearpair')
    m = gbd.arch.parts(C.res).meshes;
    sets = sets(~endsWith({m.key}, '_pr'));
end
n = numel(sets);
runs = struct('set', {}, 'in', {}, 'out', {});
base = gbd.calc.defaults(D);
for k = 1:n
    in = base;
    for id = reshape(intersect(fieldnames(sets(k).values), fieldnames(base)), 1, [])
        in.(id{1}) = sets(k).values.(id{1});
    end
    if isfield(in, 'housingtherm_second')
        in.housingtherm_second = 'pde';                     % its criteria trust the result only then
    end
    if strcmp(e.id, 'calc.bearing')
        out = gbd.calc.bearing.compute(in, 'bore');         % the checks and the pick, without the table
    else
        out = e.compute(in);
    end
    set = struct('k', k, 'label_tr', sets(k).label_tr, 'label_en', sets(k).label_en);
    runs(k) = struct('set', set, 'in', in, 'out', out);
    unsure = {};
    if isfield(out, 'unsure')
        unsure = out.unsure;
    end
    y = [gbd.audit.result(e.id, set, loadOf(e.id, k), out.checks, unsure), valueRows(e.id, set, out)];
    switch e.id
        case 'calc.bearing'
            C.bearings = [C.bearings, reshape(gbd.cad.bearingSelections(in, out, C.res), 1, [])];
        case 'calc.planetary'
            if plain
                y = y(~ismember({y.id}, {'L10_mis', 's0'}));
            end
        case 'calc.thermal'
            if ~any(strcmp({y.id}, 'liner'))        % its page lists the liners only where there are some
                y = [y, nothing(e.id, set, 'liner', 'thermal_check_liner', 'µm', 'audit_reason_no_liner')]; %#ok<AGROW>
            end
        case 'calc.special'
            for id = setdiff({'carrier_stress', 'planet_out'}, {y.id})      % a design without planets
                y = [y, nothing(e.id, set, id{1}, ['special_check_' id{1}], '–', 'audit_reason_no_planets')]; %#ok<AGROW>
            end
    end
    x = [x, y]; %#ok<AGROW>
end
if strcmp(e.id, 'calc.film') && n > 0 && ~any(endsWith({x.id}, '_ring'))
    for id = {'flank_fracture', 'micropitting'}     % the checks of a ring, in a design without one
        x = [x, nothing(e.id, set, [id{1} '_ring'], ['film_check_' id{1}], '–', 'audit_reason_no_ring')]; %#ok<AGROW>
    end
end
C.runs.(strrep(e.id, '.', '_')) = runs;
if strcmp(e.id, 'calc.shafthub')
    x = betterJoint(x, runs);
elseif strcmp(e.id, 'production.heat')
    [y, C] = otherHeat(C, n);
    x = [x, y];
end
end

function c = nothing(tool, set, id, label, unit, why)
% A check of a part the design does not have; label and why are keys of the dictionaries.
c = gbd.calc.check(id, gbd.calc.shared.say(label), 'not_evaluated', NaN, NaN, unit, gbd.calc.shared.say(why));
c = gbd.audit.result(tool, set, '', c);
c.state = 'nothing';
end

function load = loadOf(id, k)
% The load of set k: the housing has the design torque and the limit load in turn
% (gbd.calc.housingfea.designSets).
load = '';
if strcmp(id, 'advanced.housingfea')
    load = 'rated';
    if mod(k, 2) == 0
        load = 'limit';
    end
end
end

function x = valueRows(tool, set, out)
% The results a criterion with a limit of the company rests on when the page has no limit for
% them, so that no check of theirs is there: the rows of the same name, as values.
k = gbd.audit.criteria();
from = [k(strcmp({k.origin}, 'company')).from];
ids = extractAfter(from(startsWith(from, [tool ':'])), ':');
ids = setdiff(ids, {out.checks.id});
c = gbd.calc.check();
for r = reshape(out.rows(ismember({out.rows.id}, ids)), 1, [])
    c(end + 1) = gbd.calc.check(r.id, {r.label_tr, r.label_en}, 'pass', r.value, NaN, r.unit, {'', ''}); %#ok<AGROW>
end
x = gbd.audit.result(tool, set, '', c);
if ~isempty(x)
    [x.state] = deal('value');
end
end

function x = betterJoint(x, runs)
% Of a key and a spline tried on the same seat the one that holds, else the one that misses
% its limits by less.
for k = 1:numel(runs) - 1
    if ~(strcmp(runs(k).in.joint, 'key') && strcmp(runs(k + 1).in.joint, 'spline'))
        continue
    end
    use = arrayfun(@(j) most(x([x.set] == j)), [k, k + 1]);
    worse = k + (use(1) <= use(2));
    x = x([x.set] ~= worse);
end

    function u = most(y)
        % the largest share of its limit a check of this joint uses
        u = max([[y.value] ./ [y.limit], Inf * any(strcmp({y.state}, 'not_evaluated'))]);
        if isempty(u) || isnan(u)
            u = Inf;
        end
    end
end

% ---------------------------------------------------------------- temperatures

function [x, C, n] = thermalChecks(C, e)
% The page on the temperatures. The quick check does not calculate it: it reads what the warm
% bearings left when the design was sized (res.R.sized.running), and leaves open what fails with
% the worst coefficients only. No such check where the temperatures are not known. The checks with
% the least room come first, for a row that is left open shows its first one.
if strcmp(C.tier, 'final')
    [x, C, n] = calculator(C, e);
    return
end
[x, n] = deal(gbd.audit.result(), 0);
if ~isfield(C.res.R, 'sized') || ~isfield(C.res.R.sized, 'running') || isempty(C.res.R.sized.running)
    return
end
n = 1;
room = [];
for r = reshape(C.res.R.sized.running, 1, [])
    at = struct('k', n, 'label_tr', r.name{1}, 'label_en', r.name{2});
    c = [warmCheck('play', r.S(2) - r.needed, NaN, 0, 'µm', 'min'), ...
        warmCheck('bearing_temp', r.hot(2), r.hot(1), gbd.calc.bearing.steelLimit(r.steel), '°C', 'max')];
    if ~isnan(r.hold(end))                          % a planet bearing has no ring on a shaft
        c(end + 1) = warmCheck('inner_fit', r.hold(end), r.mid, 0, 'µm', 'min'); %#ok<AGROW>
    end
    x = [x, gbd.audit.result(e.id, at, '', c)]; %#ok<AGROW>
    room = [room, [c.value] - [c.limit]]; %#ok<AGROW>
    room(end - numel(c) + 2) = -room(end - numel(c) + 2);          % the temperature has a largest value
end
[~, order] = sort(room);
x = x(order);
end

function c = warmCheck(id, worst, middle, limit, unit, sense)
% The check id of the temperature page for one bearing: worst is its value with the worst
% coefficients, middle that with the middle ones, NaN where the sizing did not keep it. Only a
% middle value beyond the limit is a finding, as on the page.
label = gbd.calc.shared.say(['thermal_check_' id]);
way = 1 - 2 * strcmp(sense, 'max');
if isnan(worst)
    [state, value, why] = deal('not_evaluated', NaN, gbd.calc.shared.say('audit_reason_no_value'));
elseif way * worst > way * limit || (way < 0 && worst == limit)
    [state, value, why] = deal('pass', worst, gbd.calc.shared.limitReason(worst, limit, unit, sense));
elseif way * middle < way * limit
    [state, value, why] = deal('finding', middle, gbd.calc.shared.limitReason(middle, limit, unit, sense));
else
    [state, value, why] = deal('not_evaluated', worst, gbd.calc.shared.say('audit_reason_worst'));
end
c = gbd.calc.check(id, label, state, value, limit, unit, why);
end

% ---------------------------------------------------------------- parts and production

function C = withPlan(C)
% The part plan with the bearings chosen, without the oil system.
if isfield(C.more, 'plan')
    return
elseif isfield(C.failed, 'calc_bearing')            % no plan with stand-ins for the bearings
    error('gbd:audit:bearings', '%s', C.failed.calc_bearing{2});
end
opts = struct();
if ~isempty(C.bearings)
    opts.bearings = C.bearings;
end
C.more.plan = gbd.cad.partPlan(C.res, opts);
end

function C = withHeat(C)
% The heat treatment of every part that is made.
if isfield(C.more, 'heat')
    return
end
C = withPlan(C);
C.more.heat = struct();
for p = reshape(C.more.plan.parts, 1, [])
    id = gbd.prod.defaultGrade(p);
    h = [];
    if ~isempty(id)
        h = gbd.prod.heat(p, gbd.prod.grade(id), struct('res', C.res));
    end
    C.more.heat.(matlab.lang.makeValidName(p.id)) = h;
end
end

function [x, C, n] = planChecks(C)
% The findings of the part plan, one check per kind of finding. The detailed check makes the
% plan with the oil system too, which takes a second or two, and reads what that adds. An outer
% oil tube without a place for a clamp does not fail: a bracket there is a matter of the detail
% drawing. Its check is not evaluated and its reason says what to do.
C = withPlan(C);
n = 1;
whole = gbd.calc.shared.say('audit_part_whole');
F = found(C.more.plan, whole);
if strcmp(C.tier, 'final')
    opts = struct('lube', true);
    if ~isempty(C.bearings)
        opts.bearings = C.bearings;
    end
    opts.agb = hasBox(C.res);               % the accessory gearbox with its joint to the reducer
    more = found(gbd.cad.partPlan(C.res, opts), whole);
    F = [F, more(~ismember({more.code}, {F.code}))];
end
k = gbd.audit.criteria();
from = [k(strcmp({k.tier}, 'fast') | strcmp({k.tier}, C.tier)).from];
codes = extractAfter(from(startsWith(from, 'cad.parts:')), ':');
DETAIL = {'tube_clamp'};
x = gbd.audit.result();
label = gbd.calc.shared.say('audit_check_layout');
for code = unique([codes, {F.code}], 'stable')
    f = F(strcmp({F.code}, code{1}));
    [state, part, why] = deal('pass', whole, {'', ''});
    if ~isempty(f)
        [state, part] = deal('finding', f(1).part);
        t = cat(1, f(1:min(end, 3)).msg);
        why = {strjoin(t(:, 1), ' '), strjoin(t(:, 2), ' ')};
        if any(strcmp(code{1}, DETAIL))
            state = 'not_evaluated';
        end
    end
    set = struct('k', 1, 'label_tr', part{1}, 'label_en', part{2});
    y = gbd.audit.result('cad.parts', set, '', gbd.calc.check(code{1}, label, state, numel(f), 0, '–', why));
    if isempty(f) && startsWith(code{1}, 'agb_') && ~hasBox(C.res)
        why = gbd.calc.shared.say('audit_reason_agb');      % nothing was drawn that could hold
        [y.state, y.reason_tr, y.reason_en] = deal('nothing', why{:});
    end
    x = [x, y]; %#ok<AGROW>
end
end

function yes = hasBox(res)
% The accessory gearbox was calculated beside the design and one was found.
yes = isfield(res, 'agb') && ~isempty(res.agb) && isequal(res.agb.found, true);
end

function F = found(P, whole)
% The findings of the plan P: code, msg {tr, en} and part {tr, en}, whole for the whole plan.
F = struct('code', {}, 'msg', {}, 'part', {});
for f = reshape(P.findings, 1, [])
    F(end + 1) = struct('code', f.code, 'msg', {{f.msg_tr, f.msg_en}}, 'part', {whole}); %#ok<AGROW>
end
for p = reshape(P.parts, 1, [])
    for f = reshape(p.findings, 1, [])
        F(end + 1) = struct('code', f.code, 'msg', {{f.msg_tr, f.msg_en}}, 'part', {{p.name_tr, p.name_en}}); %#ok<AGROW>
    end
end
end

function [x, C, n] = dfmChecks(C)
% The rules of manufacturability for every part that is made.
C = withHeat(C);
x = gbd.audit.result();
n = 0;
for p = reshape(C.more.plan.parts, 1, [])
    c = gbd.prod.dfm(p, C.more.heat.(matlab.lang.makeValidName(p.id)), ...
        struct('bearings', gbd.prod.bearingsOn(C.more.plan, p.id)));     % their corners limit the fillets
    if isempty(c)
        continue
    end
    n = n + 1;
    for j = find(strcmp({c.state}, 'not_evaluated'))    % which part, and which of its sizes
        [c(j).reason_tr, c(j).reason_en] = deal(c(j).evidence_tr, c(j).evidence_en);
    end
    y = gbd.audit.result('production.dfm', struct('k', n, 'label_tr', p.name_tr, 'label_en', p.name_en), '', c);
    x = [x, y]; %#ok<AGROW>
end
end

function [x, C] = otherHeat(C, n)
% The heat treatment of the parts without teeth: the page takes only gears from a design.
C = withHeat(C);
x = gbd.audit.result();
for p = reshape(C.more.plan.parts, 1, [])
    h = C.more.heat.(matlab.lang.makeValidName(p.id));
    if isempty(h) || any(strcmp(p.kind, {'gear', 'ring'}))
        continue
    end
    n = n + 1;
    x = [x, gbd.audit.result('production.heat', struct('k', n, 'label_tr', p.name_tr, 'label_en', p.name_en), ...
        '', h.checks)]; %#ok<AGROW>
end
end

% ---------------------------------------------------------------- the accessory gearbox

function [x, C, n] = accessoryChecks(C)
% The checks of the accessory gearbox, when it was calculated beside the design.
n = 1;
whole = gbd.calc.shared.say('audit_group_accessory');
set = struct('k', 1, 'label_tr', whole{1}, 'label_en', whole{2});
c = gbd.calc.check();
if ~hasBox(C.res)
    why = gbd.calc.shared.say('audit_reason_agb');
    if isfield(C.res, 'agb') && ~isempty(C.res.agb) && ~isempty(C.res.agb.msg_tr)
        why = {C.res.agb.msg_tr, C.res.agb.msg_en};
    end
    k = gbd.audit.criteria();
    from = [k.from];
    for id = extractAfter(from(startsWith(from, 'design.agb:')), ':')
        c(end + 1) = gbd.calc.check(id{1}, whole, 'not_evaluated', NaN, NaN, '–', why); %#ok<AGROW>
    end
else
    states = struct('pass', 'pass', 'fail', 'finding', 'not_evaluated', 'not_evaluated');
    told = false;
    for a = reshape(C.res.agb.checks, 1, [])
        if strcmp(a.id, 'reducer') && strcmp(a.state, 'fail') && ~told
            told = true;                            % the message says why and names the way out
            [a.text_tr, a.text_en] = deal(C.res.agb.msg_tr, C.res.agb.msg_en);
        end
        if isfield(states, a.state)                 % 'info' is only said
            c(end + 1) = gbd.calc.check(a.id, {a.name_tr, a.name_en}, states.(a.state), a.value, a.limit, ...
                a.unit, {a.text_tr, a.text_en}); %#ok<AGROW>
        end
    end
end
x = gbd.audit.result('design.agb', set, '', c);
end

% ---------------------------------------------------------------- what the full check works out itself

function [x, C, n] = ownChecks(C, uses)
% The period to the first overhaul, the efficiency and the slope of the shafts, read from the
% calculations, the critical speeds of the propeller shaft with a propeller that tilts,
% the vibration of the gear bodies in the detailed check, and
% what the finite elements of the housing say beyond their page. One whose calculation stopped
% is not evaluated for that reason.
n = 1;
whole = gbd.calc.shared.say('audit_part_whole');
one = struct('k', 1, 'label_tr', whole{1}, 'label_en', whole{2});
x = gbd.audit.result();
if isfield(C.runs, 'calc_bearing')
    o = gbd.maint.interval('overhaul', struct('brg', C.bearings, 'life', gbd.maint.life(C.res, C.bearings)));
    x = [x, valueOf(one, 'overhaul', o.value, 'h', {o.reason_tr, o.reason_en}, 'production.maintenance')];
end
if isfield(C.runs, 'calc_efficiency')
    h = C.runs.calc_efficiency(1).out.headline;
    x = [x, valueOf(one, 'efficiency', h.value, h.unit, {'', ''}, 'calc.efficiency')];
end
if isfield(C.runs, 'calc_shaft')
    for r = C.runs.calc_shaft
        t = r.out.rows(ismember({r.out.rows.id}, {'theta_A', 'theta_B'}));
        if ~isempty(t)
            x = [x, valueOf(r.set, 'shaft_slope', max(abs([t.value])), 'rad', {'', ''}, 'calc.shaft')]; %#ok<AGROW>
        end
    end
    x = [x, propWhirl(C.res)];
end
if strcmp(C.tier, 'final') && ~isfield(C.failed, 'calc_bearing')     % some seconds
    C = withPlan(C);
    [y, C.more.gears] = gbd.audit.gearRows(C.res, C.more.plan.parts);
    [~, first] = sort([y.value]);                       % where several are undecided the row names the weakest
    x = [x, y(first)];
end
[y, C] = gbd.audit.housingRows(C);
x = [x, y];
for id = reshape(fieldnames(uses), 1, [])
    tool = strrep(uses.(id{1}), '.', '_');
    if isfield(C.failed, tool)
        label = gbd.calc.shared.say(['audit_check_' id{1}]);
        c = gbd.calc.check(id{1}, label, 'not_evaluated', NaN, NaN, '–', C.failed.(tool));
        for load = {'rated', 'limit'}
            x = [x, gbd.audit.result('design.audit', one, load{1}, c)]; %#ok<AGROW>
        end
    end
end
end

function x = propWhirl(res)
% The critical speeds of the propeller shaft with a propeller that tilts: the whirl in the
% direction of the shaft against the margin of the design, the one against it as a value.
say = @gbd.calc.shared.say;
r = gbd.calc.shaft.propWhirl(res);
set = struct('k', 1, 'label_tr', r.label_tr, 'label_en', r.label_en);
none = say('audit_reason_prop_data');
x = gbd.audit.result('design.audit', set, '', gbd.calc.shared.limitCheck('prop_whirl', ...
    say('audit_check_prop_whirl'), r.n_fwd, r.n_lim, 'rpm', 'min', none));
x.page = 'calc.shaft';
why = none;
if ~r.missing
    num = @(v) {gbd.ui.fmtShort(v, 'tr', Inf), gbd.ui.fmtShort(v, 'en', Inf)};
    why = say('audit_reason_prop_whirl_back', num(r.n_bwd), num(r.n), num(r.n_max));
end
x = [x, valueOf(set, 'prop_whirl_back', r.away, '%', why, 'calc.shaft')];
end

function x = valueOf(set, id, value, unit, why, page)
% A value of the full check itself, without a limit of its own; not evaluated when there is
% none.
label = gbd.calc.shared.say(['audit_check_' id]);
state = 'pass';
if ~isfinite(value)
    state = 'not_evaluated';
    if isempty(why{1})
        why = gbd.calc.shared.say('audit_reason_no_value');
    end
end
x = gbd.audit.result('design.audit', set, '', gbd.calc.check(id, label, state, value, NaN, unit, why));
x.page = page;
if strcmp(state, 'pass')
    x.state = 'value';
end
end
