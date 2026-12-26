function out = compute(in)
%COMPUTE The special load cases of an aircraft gearbox and how long it runs without oil.
%   out = gbd.calc.special.compute(in) follows the calculator contract (gbd.calc.validateOut) for
%   the inputs in of gbd.calc.special.spec.
%
%   Each case has its function, which states its loads and what it assumes; the smallest safety
%   factor of its parts, over the one required, is the value of its check, at least 1:
%     prop_fault            propeller control fault: kprop (1.25 * 1.6) times the take-off torque in
%                           level flight, nothing yields (gbd.calc.special.propFault)
%     prop_fault_ultimate   the same loads kult times as large, nothing breaks
%     overtorque            kover times the torque for tover_min with the hottest oil
%                           (gbd.calc.special.overtorque)
%     carrier_stress        pins, posts and plates of the planet carriers at kover times the torque,
%                           against yielding (gbd.calc.special.carrierStress); only with carriers
%     overspeed             the turning parts at nover_pct (gbd.calc.special.overspeed); only when
%                           this limit of the engine is entered
%     planet_out            a planet carries nothing, the others carry the take-off torque
%                           (gbd.calc.special.planetOut); only with carriers. It is no rule
%     oil_loss              the minutes the gearbox runs without oil, at least need_min
%                           (gbd.calc.special.oilLoss); only when the user enters need_min. It
%                           passes when the shortest of the three runs lasts as long
%   Without nover_pct and need_min there is no verdict on them; the rows then say from which speed
%   on the first part yields (n_yield) and how many minutes the gearbox runs: dry_slow, the longest
%   of the three runs, is "at most", dry_mid the middle one and oil_loss the shortest, which is
%   the one judged.
%   The headline is the smallest of the ratios of the cases that are judged by a safety factor,
%   but planet_out, which is information; when all of them hold and only need_min is not reached,
%   it is the minutes of the shortest run. With an input that cannot be used it is not evaluated.
%   out.data holds every safety factor and the temperatures of the run without oil. Every text
%   comes from data/strings/special.csv.

S = gbd.calc.special.spec();
label = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
end
[warnings, bad] = gbd.calc.shared.checkInputs(in, S, {S.inputs(~strcmp({S.inputs.type}, 'table')).id});
G = gbd.calc.special.readParts(in);
warnings = [warnings, G.faults];
bad = [reshape(bad, 1, []), reshape(unique({G.faults.field}), 1, [])];
[M, lost] = networkOf(in);
warnings = [warnings, M.faults];
bad = [bad, reshape(lost, 1, [])];
% every gearbox has teeth, shafts, rotors and rolling bearings: without one of these tables the
% cases go on, but the whole does not pass. Carriers and flanges are not in every gearbox
empty = {'teeth', 'shafting', 'rotors', 'rollers'};
empty = empty(cellfun(@(id) isempty(G.(id)), empty) & ~ismember(empty, bad));
for id = empty
    warnings(end + 1) = gbd.calc.warn('special_empty', id{1}, 'warning', say('special_empty_msg', label.(id{1})), ...
        say('special_empty_action', label.(id{1}))); %#ok<AGROW>
end

PARTS = {'teeth', 'shafting', 'carriers', 'rollers', 'joints'};
need = struct('prop_fault', {[{'kprop'}, PARTS]}, 'prop_fault_ultimate', {[{'kprop', 'kult'}, PARTS]}, ...
    'overtorque', {{'kover', 'tover_min', 'Thot_C', 'Tscuff_C', 'SHmin', 'SFmin', 's0min', 'teeth', 'rollers'}}, ...
    'carrier_stress', {{'kover', 'carriers'}}, 'overspeed', {{'nover_pct', 'rotors', 'carriers', 'rollers'}}, ...
    'planet_out', {{'teeth', 'carriers', 'rollers'}}, ...
    'oil_loss', {[gbd.calc.thermal.metals('names'), {'need_min', 'dry_pct', 'special_oil', 'Tin_C', 'Tair_C', 'Tref_C', 'tooth_steel', 'gear_HRC', 'brg_steel', ...
    'brg_HRC', 'brg_class', 'liner_mm', 'liner_pm', 'nodes', 'links', 'oilways', 'pairs', 'bearings', 'rollers'}]});
ready = @(id) ~any(ismember(need.(id), bad));
given = @(id) any(ismember({id}, bad)) || ~isempty(in.(id));

ID = {'prop_fault', 'prop_fault_ultimate', 'overtorque'};
stages = ~isempty(G.carriers) || any(ismember({'carriers'}, bad));
if stages
    ID = [ID, {'carrier_stress', 'planet_out'}];
end
if given('nover_pct')
    ID{end + 1} = 'overspeed';
end
if given('need_min')
    ID{end + 1} = 'oil_loss';
end

% ---------------------------------------------------------------- the cases
items = gbd.calc.special.item();
if ready('prop_fault')
    ult = 1;
    if ready('prop_fault_ultimate')
        ult = in.kult;
    end
    [a, b] = gbd.calc.special.propFault(G, in.kprop, ult);
    items = [items, a, b(1:(ready('prop_fault_ultimate') * numel(b)))];
end
if ready('overtorque')
    T_S = in.Tscuff_C;
    if isempty(T_S)
        T_S = gbd.therm.oilLimits(char(in.special_oil)).T_scuff;
    end
    items = [items, gbd.calc.special.overtorque(G, struct('k', in.kover, 'minutes', in.tover_min, 'T_in', in.Thot_C, ...
        'T_scuff', T_S, 'SH', in.SHmin, 'SF', in.SFmin, 's0', in.s0min))];
end
worst = struct('speed', NaN, 'name', {{'', ''}});
if ready('carrier_stress')
    for c = G.carriers
        r = gbd.calc.special.carrierStress(c, in.kover, 1);
        for what = {'pin', 'post', 'plate'}
            if r.(what{1}) > 0
                items(end + 1) = gbd.calc.special.item('carrier_stress', c.name, what{1}, c.Re / r.(what{1})); %#ok<AGROW>
            end
        end
    end
end
side = [];
if stages && ready('planet_out')
    [a, side] = gbd.calc.special.planetOut(G, 1);
    items = [items, a];
end
if ~any(ismember({'rotors', 'carriers', 'rollers'}, bad)) && ~isempty([G.rotors.r_o, G.carriers.a])
    f = 1;
    if given('nover_pct') && ready('overspeed')
        f = in.nover_pct / 100;
    end
    [a, worst] = gbd.calc.special.overspeed(G, f);
    if given('nover_pct') && ready('overspeed')
        items = [items, a];
    end
end
dry = [];
if ~any(ismember(setdiff(need.oil_loss, 'need_min'), bad)) && ~isempty(M.N)
    share = in.dry_pct / 100 / max(topOf(in, bad), eps);        % of the take-off torque
    [s0, P_brg, n_brg] = loadsOf(G, M.bearings, share);
    dry = gbd.calc.special.oilLoss(M, struct('f_T', in.dry_pct / 100, 'flows', struct('oil', char(in.special_oil)), ...
        'T_feed', in.Tin_C, 'T_air', in.Tair_C, 'T_ref', in.Tref_C, 'class', char(in.brg_class), 'liner', in.liner_mm, ...
        'liner_pm', in.liner_pm, 'metals', gbd.calc.thermal.metals(in), 'gear_steel', char(in.tooth_steel), 'gear_HRC', in.gear_HRC, ...
        'brg_steel', char(in.brg_steel), 'brg_HRC', in.brg_HRC, 'teeth', teethOf(G.teeth, M.pairs, ...
        share), 's0', s0, 'P', P_brg, 'n', n_brg, 'Ra', 0.3, 'end_min', 120));
end

% ---------------------------------------------------------------- checks and warnings
checks = gbd.calc.check();
unsure = {};                                % checks that only the worst estimate fails (gbd.audit.result)
ratio = NaN;
own = items(~strcmp({items.id}, 'planet_out'));
if ~isempty(own)
    own = own(weakest(own));                % the place the headline speaks of
    ratio = own.ratio;
end
for id = ID
    name = say(['special_check_' id{1}]);
    if strcmp(id{1}, 'oil_loss')
        [checks(end + 1), w] = dryCheck(name); %#ok<AGROW>
        warnings = [warnings, w]; %#ok<AGROW>
        continue
    end
    one = items(strcmp({items.id}, id{1}));
    if isempty(one)
        why = say('special_reason_none');
        if ~ready(id{1})
            why = say('special_reason_inputs', names(intersect(need.(id{1}), bad, 'stable'), label));
        end
        checks(end + 1) = gbd.calc.check(id{1}, name, 'not_evaluated', NaN, NaN, '–', why); %#ok<AGROW>
        continue
    end
    k = weakest(one);
    q = one(k);
    x = q.ratio;
    [state, words] = deal('pass');
    if ~(x >= 1)
        [state, words] = deal('finding');
        if strcmp(q.what, 'scuffing_worst')
            words = 'unsure';               % it holds in the middle, not in the worst run
            unsure{end + 1} = id{1}; %#ok<AGROW>
        end
    end
    t = say(['special_' id{1} '_' words], q.name, word(['what_' q.what]), low(q.value, q.need), gbd.calc.shared.short(q.need));
    checks(end + 1) = gbd.calc.check(id{1}, name, state, x, 1, '–', t); %#ok<AGROW>
    if strcmp(state, 'finding')
        severity = 'warning';
        if strcmp(id{1}, 'planet_out')
            severity = 'info';
        end
        act = say(['special_act_' q.what]);
        if strcmp(id{1}, 'planet_out')
            act = say('special_planet_out_action');
        end
        warnings(end + 1) = gbd.calc.warn(['special_' id{1}], fieldOf(q, G), severity, t, act); %#ok<AGROW>
    end
end
if ~isempty(dry) && dry.minutes(2) == 0 && ~any(strcmp({warnings.code}, 'special_oil_loss'))
    e = dry.event(2);
    field = 'dry_pct';
    if strcmp(e.kind, 'play')
        field = 'brg_class';
    end
    warnings(end + 1) = gbd.calc.warn('special_dry_start', field, 'info', say(['special_start_' e.kind], e.name), ...
        say(['special_start_' e.kind '_action'], label.(field)));
end

% ---------------------------------------------------------------- rows
rows = gbd.calc.row();
SRC = struct('prop_fault', '14 CFR 25.361(a)(1)(iii), (a)(2)(i)', 'prop_fault_ultimate', '14 CFR 25.303, 25.361(a)(1)(iii), (a)(2)(i)', ...
    'overtorque', '14 CFR 33.84; CS-E 820', 'carrier_stress', 'gbd.calc.carrierfea.carrierBeams', ...
    'overspeed', 'CS-E 830', 'planet_out', 'gbd.calc.special.planetOut');
for id = reshape(unique({items.id}, 'stable'), 1, [])
    one = items(strcmp({items.id}, id{1}));
    [~, order] = sort([one.ratio]);
    for j = 1:min(3, numel(one))            % the three nearest to their limit
        q = one(order(j));
        rows(end + 1) = gbd.calc.row(sprintf('%s_%d', id{1}, j), say(['special_row_' id{1}], q.name, word(['what_' q.what])), ...
            sprintf('S_{%s,%d}', letterOf(id{1}), j), q.value, '–', say('special_m_item', gbd.calc.shared.short(q.need)), ...
            SRC.(id{1})); %#ok<AGROW>
    end
end
if isfinite(worst.speed)
    rows(end + 1) = gbd.calc.row('n_yield', say('special_row_n_yield'), 'n_{y}', 100 * worst.speed, '%', ...
        say('special_m_n_yield', worst.name), 'gbd.calc.special.ringStress');
end
for k = 1:numel(side)
    rows(end + 1) = gbd.calc.row(sprintf('side_%d', k), say('special_row_side', side(k).name), sprintf('F_{s,%d}', k), side(k).F, 'N', ...
        say('special_m_side', gbd.calc.shared.short(side(k).g)), 'gbd.calc.special.planetOut'); %#ok<AGROW>
end
if ~isempty(dry)
    dryRows();
end

% ---------------------------------------------------------------- headline, summary, drawings
judged = {'min', 1};
h = gbd.calc.shared.headline(say('special_headline'), ratio, '–', checks(~strcmp({checks.id}, 'planet_out')), judged);
if ~(isempty(bad) && isempty(empty)) && strcmp(h.state, 'pass')
    h.state = 'not_evaluated';              % a value or a table is missing: no verdict on the whole
end
state = h.state;
oil = checks(strcmp({checks.id}, 'oil_loss'));
if ratio >= 1 && ~isempty(oil) && strcmp(oil.state, 'finding')
    state = 'oil';                          % every part holds, only the minutes are too few
    h = gbd.calc.shared.headline(say('special_row_oil_loss'), oil.value, 'min', oil, {'min', in.need_min});
end
t = say('special_summary_none');
if isfinite(ratio)
    if strcmp(state, 'finding') && strcmp(own.what, 'scuffing_worst')
        state = 'unsure';
    end
    t = say(['special_summary_' state], own.name, word(['what_' own.what]), word(['case_' own.id]));
end
if ~isempty(dry)
    t = strcat(t, {' '}, minutesText(dry));
    if ~given('need_min')
        t = strcat(t, {' '}, say('special_summary_no_need', label.need_min));
    end
end
if ~given('nover_pct') && isfinite(worst.speed)
    t = strcat(t, {' '}, say('special_summary_no_speed', label.nover_pct));
end
figures = {};
if ~isempty(items)
    figures{end + 1} = @(ax, lang) drawCases(ax, lang, items);
end
if ~isempty(dry)
    figures = [figures, {@(ax, lang) drawDry(ax, lang, dry, M), @(ax, lang) drawStrength(ax, lang, dry), ...
        @(ax, lang) drawPlay(ax, lang, dry)}];
end
out = struct('headline', h, 'summary_tr', t{1}, 'summary_en', t{2}, 'rows', rows, 'checks', checks, ...
    'warnings', warnings, 'figures', {figures}, 'zero_load', false);
out.data = @() dataOf(items, dry, M);
out.unsure = unsure;

    function [c, w] = dryCheck(name)
        % The minutes without oil against those the user needs.
        w = gbd.calc.warn();
        if isempty(dry) || any(ismember({'need_min'}, bad))
            why = say('special_reason_inputs', names(intersect(need.oil_loss, bad, 'stable'), label));
            if isempty(M.N) && ~any(ismember({'nodes', 'links', 'oilways'}, bad))
                why = say('special_reason_network');
            end
            c = gbd.calc.check('oil_loss', name, 'not_evaluated', NaN, NaN, 'min', why);
            return
        end
        m = min(dry.minutes, 120);
        [fast, e] = deal(m(1), dry.event(1));
        if fast >= in.need_min
            c = gbd.calc.check('oil_loss', name, 'pass', fast, in.need_min, 'min', say('special_oil_loss_pass', gbd.calc.special.minutes(fast), in.need_min));
            return
        end
        t = say('special_oil_loss_unsure', gbd.calc.special.minutes(m(3)), gbd.calc.special.minutes(fast), in.need_min, e.name, word(['end_' e.kind]));
        if m(3) < in.need_min               % not even the longest run is enough
            e = dry.event(3);
            t = say('special_oil_loss_finding', gbd.calc.special.minutes(m(3)), in.need_min, e.name, word(['end_' e.kind]));
        end
        c = gbd.calc.check('oil_loss', name, 'finding', fast, in.need_min, 'min', t);
        w = gbd.calc.warn('special_oil_loss', 'dry_pct', 'warning', t, say(['special_dry_act_' e.kind], label.dry_pct));
    end

    function dryRows()
        % What the run without oil gives.
        HAN = 'NASA/TM-2014-218396; NASA/TM-2011-217106; NASA TP-2367';
        NET = 'gbd.calc.special.oilLoss';
        order = [3 2 1];
        key = {'dry_slow', 'dry_mid', 'oil_loss'};
        symbol = {'t_{max}', 't_{mid}', 't_{min}'};
        for n = 1:3
            m = dry.minutes(order(n));
            e = dry.event(order(n));
            t = say('special_m_dry_none');
            if isfinite(m)
                t = say('special_m_dry', e.name, word(['end_' e.kind]), gbd.calc.shared.short(e.T));
            end
            rows(end + 1) = gbd.calc.row(key{n}, say(['special_row_' key{n}]), symbol{n}, min(m, 120), 'min', t, HAN); %#ok<AGROW>
        end
        rows(end + 1) = gbd.calc.row('dry_film', say('special_row_dry_film'), 't_{film}', dry.film(2), 'min', ...
            say('special_m_dry_film', gbd.calc.shared.short(dry.film(1)), gbd.calc.shared.short(dry.film(3))), HAN);
        kind = {'soft', 'play', 'backlash', 'raceway', 'brg_range', 'tooth', 'range'};
        for n = 1:numel(kind)               % when each kind of end comes, middle run
            e = dry.events(strcmp({dry.events.kind}, kind{n}));
            if ~isempty(e)
                rows(end + 1) = gbd.calc.row(['end_' kind{n}], say(['special_row_end_' kind{n}]), sprintf('t_{%d}', n), e(1).t, ...
                    'min', say('special_m_end', e(1).name, gbd.calc.shared.short(e(1).T)), NET); %#ok<AGROW>
            end
        end
        at = [5 10 15 30 60];
        gear = ismember(M.group, {'gear', 'ring'});
        at = at(at <= dry.minutes(2) & any(gear));      % later the numbers have no meaning
        for n = 1:numel(at)
            i = find(dry.t >= at(n) - 1e-9, 1);
            T = dry.T(i, :);
            T(~gear) = -Inf;
            [T, node] = max(T);
            rows(end + 1) = gbd.calc.row(sprintf('T_%d', at(n)), say('special_row_T', at(n)), sprintf('T_{%d}', at(n)), T, '°C', ...
                say('special_m_T', M.label(node, :)), NET); %#ok<AGROW>
        end
        if any(isfinite(dry.SF))
            i = min([find(dry.t >= min(dry.minutes(2), 120) - 1e-9, 1), numel(dry.t)]);
            rows(end + 1) = gbd.calc.row('SH_hot', say('special_row_SH_hot'), 'S_{H,hot}', dry.SH(i), '–', ...
                say('special_m_hot', gbd.calc.shared.short(dry.SH(1))), 'NASA TN D-8031; Carpenter, Pyrowear 53');
            rows(end + 1) = gbd.calc.row('SF_hot', say('special_row_SF_hot'), 'S_{F,hot}', dry.SF(i), '–', ...
                say('special_m_hot', gbd.calc.shared.short(dry.SF(1))), 'NASA TN D-8031; Carpenter, Pyrowear 53');
        end
    end
end

function [M, lost] = networkOf(in)
% The thermal network of the page; an empty one when its tables are empty, with the ids of the
% tables at fault.
none = true;
for id = {'nodes', 'links', 'oilways'}
    none = none && istable(in.(id{1})) && height(in.(id{1})) == 0;
end
if none
    M = struct('faults', gbd.calc.warn(), 'N', [], 'pairs', [], 'bearings', []);
    lost = {};
    return
end
M = gbd.calc.thermal.readTables(in);
M.faults = M.faults(~strcmp({M.faults.field}, 'shafts'));
lost = unique({M.faults.field}, 'stable');
end

function top = topOf(in, bad)
top = 1;
if ~any(ismember({'top_pct'}, bad))
    top = in.top_pct / 100;
end
end

function q = teethOf(teeth, pairs, f)
% The teeth of the table with the pair and gear of the network they belong to, and their static
% safety factors at f times the take-off torque. The two gears of a mesh stand in the order of
% the network's pair, gear 1 first, and their names begin with that of the pair.
q = struct('name', {}, 'pair', {}, 'gear', {}, 'SH', {}, 'SF', {});
for t = teeth
    k = find(arrayfun(@(p) startsWith(t.part, [p.pair '_']), pairs), 1);
    if isempty(k)
        continue
    end
    gear = 1 + any([q.pair] == k);          % the first of the two rows of a mesh is gear 1
    q(end + 1) = struct('name', {t.name}, 'pair', k, 'gear', gear, 'SH', t.SH / sqrt(f), 'SF', t.SF / f); %#ok<AGROW>
end
end

function t = minutesText(dry)
% How long the gearbox runs without oil at most, the range, and what fails first.
m = min(dry.minutes, 120);
e = dry.event(3);
if ~isfinite(dry.minutes(3))
    t = say('special_minutes_long', gbd.calc.special.minutes(m(2)), gbd.calc.special.minutes(m(1)));
elseif m(3) < 1
    t = say('special_minutes_none', e.name, word(['end_' e.kind]));
else
    t = say('special_minutes', gbd.calc.special.minutes(m(3)), gbd.calc.special.minutes(m(2)), gbd.calc.special.minutes(m(1)), e.name, word(['end_' e.kind]));
end
end

function [s, P, n] = loadsOf(G, bearings, f)
% The bearings of the network at f times the take-off torque: static safety factor s, load P [N] of all
% that share a node, speed n [rpm] of one ring against the other; NaN for one the table of the bearings
% does not name. The network has two roller bearings on a shaft, _rear and _front, the table one row for
% them, and calls the input shaft inp.
[s, P, n] = deal(nan(1, numel(bearings)));
for k = 1:numel(bearings)
    j = find(strcmpi({G.rollers.part}, bearings(k).part), 1);
    if isempty(j)
        j = find(strcmpi({G.rollers.part}, regexprep(bearings(k).part, {'_(rear|front)$', '^brg_pinion_'}, {'', 'brg_inp_'})), 1);
    end
    if ~isempty(j)
        q = G.rollers(j);
        P(k) = hypot(f * q.P_T + q.P_0, q.F_c);
        s(k) = q.C0 / P(k);
        n(k) = q.n;
        if q.stage > 0 && q.stage <= numel(G.carriers)
            P(k) = G.carriers(q.stage).N * P(k);
        end
    end
end
end

function k = weakest(items)
% The place that decides: the smallest ratio. A place that fails goes before one that fails only in
% the worst run.
r = [items.ratio];
unsure = strcmp({items.what}, 'scuffing_worst');
if any(r(~unsure) < 1)
    r(unsure) = Inf;
end
[~, k] = min(r);
end

function f = fieldOf(q, G)
% The input the finding of the item q belongs to; G holds the parts of every table.
in = @(list) any(arrayfun(@(p) isequal(p.name, q.name), G.(list)));
switch q.what
    case {'flank', 'root'}
        f = 'teeth';
    case {'scuffing', 'scuffing_worst'}
        f = 'Thot_C';
    case 'raceway'
        f = 'rollers';
    case 'burst'
        f = 'rotors';
    case {'pin', 'post', 'plate'}
        f = 'carriers';
    otherwise
        f = 'shafting';
        if in('joints')
            f = 'joints';
        elseif in('carriers')
            f = 'carriers';
        end
end
end

function c = letterOf(id)
% The letter of a case in the symbols of its rows.
c = struct('prop_fault', 'p', 'prop_fault_ultimate', 'u', 'overtorque', 'o', 'carrier_stress', 'c', 'overspeed', 'n', ...
    'planet_out', 'r').(id);
end

function t = names(ids, label)
% The names of inputs in both languages, one after the other.
ids = unique(ids, 'stable');
t = {strjoin(cellfun(@(id) label.(id){1}, ids, 'UniformOutput', false), ', '), ...
    strjoin(cellfun(@(id) label.(id){2}, ids, 'UniformOutput', false), ', ')};
end

function t = low(x, limit)
t = gbd.calc.shared.short(x, limit);
end

function t = word(key)
t = say(['special_' key]);
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
