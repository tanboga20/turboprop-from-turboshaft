function out = compute(in)
%COMPUTE The temperatures of a gearbox and what they do to its clearances, fits and materials.
%   out = gbd.calc.thermal.compute(in) follows the calculator contract
%   (gbd.calc.validateOut) for the inputs in of gbd.calc.thermal.spec.
%
%   The gearbox is a thermal network (gbd.calc.thermal.readTables, network). It is solved at
%   the take-off power and the maximum continuous power, each held until all is warm, in
%   cruise when its torque is given, at the ground idle, and through a cold start
%   (gbd.therm.operate). The heat transfer coefficients are uncertain: every temperature has a
%   middle value and a range, and every check is made at the middle and at the bad corner, all
%   coefficients at once at their worst ends for the thing checked (gbd.therm.corner). Beside
%   the bound of a temperature stands the value that 95 of 100 calculations with random
%   coefficients stay below (gbd.therm.draws); no check is made with it. A cold
%   start is followed with the middle coefficients and with those worst for the clearance of
%   the tightest bearing.
%   Checks. The state is 'pass' only where the bad corner passes. Where the middle passes and
%   the corner does not, it is a finding too, whose text says that the result is not certain
%   and which temperature to measure:
%     play          the clearance left in every bearing, above 0
%     backlash      the clearance left between the teeth of every pair, above 0
%     inner_fit     the inner rings stay tight on their shafts
%     outer_fit     the outer rings of the roller bearings do not get looser than in a seat
%                   H7 at 20 °C, unless they are kept from turning
%     liner         liners stay tight in the housing without overstressing it (only with them)
%     float         a warm shaft has room to grow in its free bearing
%     gear_temper   gears, shafts, pins and carriers below the temperature their steel softens at
%     bearing_temp  bearings below the highest temperature of their maker. To the planet rollers 7 K
%                   are added: that is how much colder than measured the network came out for
%                   the planet bearing of the UH-60A helicopter (NASA TP-2911)
%     housing_age   the housing below the temperature at which its aluminium ages
%     oil_limit     the oil below the highest temperature of its maker
%     scuffing      the temperature between the teeth of every pair, that of the teeth and the
%                   flash (gbd.therm.flash): the best estimate at most the mean scuffing
%                   temperature of the oil, the worst at most the temperature at which one gear
%                   in ten scuffs (gbd.therm.scuff). gbd.therm.provenGears holds the gears the
%                   method was tried on
%     balance       the heat that comes in goes out, within 0.01 %
%   The headline is the clearance left, in the bearing or gear pair that has used up most of
%   its own. out.data holds the temperatures of every operating point and the cold start.
%   Every text comes from data/strings/thermal.csv and expansion.csv.

S = gbd.calc.thermal.spec();
label = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
end
[warnings, bad] = gbd.calc.shared.checkInputs(in, S, {S.inputs(~strcmp({S.inputs.type}, 'table')).id});
M = gbd.calc.thermal.readTables(in);
warnings = [warnings, M.faults];
TABLES = {'nodes', 'links', 'oilways'};
lost = {M.faults.field};
bad = [bad, unique(lost)];
ID = {'play', 'backlash', 'inner_fit', 'outer_fit', 'liner', 'float', 'gear_temper', 'bearing_temp', 'housing_age', ...
    'oil_limit', 'scuffing', 'balance'};
KIND = struct('play', 'play', 'backlash', 'backlash', 'inner_fit', 'inner_fit', 'outer_fit', 'outer_fit', ...
    'liner', 'seat', 'float', 'float');
UNIT = struct('play', 'µm', 'backlash', 'mm', 'inner_fit', 'µm', 'outer_fit', 'µm', 'liner', 'µm', 'float', 'mm', ...
    'gear_temper', '°C', 'bearing_temp', '°C', 'housing_age', '°C', 'oil_limit', '°C', 'scuffing', '°C', 'balance', '%');
if ~any(strcmp(bad, 'liner_mm')) && in.liner_mm == 0
    ID(strcmp(ID, 'liner')) = [];
end

% ---------------------------------------------------------------- the network
rows = gbd.calc.row();
checks = gbd.calc.check();
figures = {};
A = [];
if isempty(setdiff(bad, {'pairs', 'bearings', 'shafts'}))
    try
        A = analyse(M, in);
    catch err
        if ~any(strcmp(err.identifier, {'gbd:therm:floating', 'gbd:therm:flow'}))
            rethrow(err);
        end
        field = TABLES{2 + strcmp(err.identifier, 'gbd:therm:flow')};
        code = ['thermal_' extractAfter(err.identifier, 'gbd:therm:')];
        nodes = strsplit(regexprep(err.message, '^.*: |\.$', ''), ', ');
        k = ismember(M.N.id, nodes);
        name = {strjoin(M.label(k, 1), ', '), strjoin(M.label(k, 2), ', ')};
        warnings(end + 1) = gbd.calc.warn(code, field, 'warning', say([code '_msg'], name), say([code '_action'], label.(field)));
        bad{end + 1} = field;
    end
end
if isempty(A)
    why = say('thermal_reason_inputs', names(bad, label));
    for id = ID
        checks(end + 1) = gbd.calc.check(id{1}, say(['thermal_check_' id{1}]), 'not_evaluated', ...
            NaN, NaN, UNIT.(id{1}), why); %#ok<AGROW>
    end
    out = result(gbd.calc.shared.headline(say('thermal_headline_none'), NaN, 'µm', checks), ...
        say('thermal_summary_none', names(bad, label)), rows, checks, warnings, figures);
    return
end

% ---------------------------------------------------------------- checks
for id = ID
    own = @(kind) A.item(strcmp({A.item.kind}, kind));
    switch id{1}
        case {'play', 'backlash', 'inner_fit', 'outer_fit', 'liner', 'float'}
            [c, w] = itemCheck(id{1}, own(KIND.(id{1})));
        case 'scuffing'
            [c, w] = scuffCheck(A.scuff);
        case 'balance'
            w = gbd.calc.warn();
            [state, t] = deal('pass', say('thermal_pass_balance'));
            if A.balance > 0.01
                [state, t] = deal('finding', say('thermal_balance_msg', about(A.balance)));
            elseif ~A.converged
                [state, t] = deal('finding', say('thermal_not_converged'));
            end
            c = gbd.calc.check('balance', say('thermal_check_balance'), state, round(A.balance, 6), 0.01, '%', t);
            if strcmp(state, 'finding')
                w = gbd.calc.warn('thermal_balance', 'nodes', 'warning', t, ...
                    say('thermal_balance_action'));
            end
        otherwise
            [c, w] = heatCheck(id{1}, A.heat.(id{1}));
    end
    checks(end + 1) = c; %#ok<AGROW>
    warnings = [warnings, w]; %#ok<AGROW>
end

% ---------------------------------------------------------------- rows
GROUPS = {'gear', 'ring', 'bearing', 'shaft', 'case', 'oil'};
limits = struct('gear', in.Tgear_C, 'ring', in.Tring_C, 'bearing', in.Tbrg_C, 'shaft', in.Tgear_C, 'case', in.Tcase_C, ...
    'oil', A.oil.T_use);
warm = cat(2, A.steady.mid);
[~, known] = gbd.therm.benchmark();
for g = GROUPS
    for k = reshape(find(strcmp(M.group, g{1})), 1, [])
        [T, s] = max(warm(k, :));
        p = A.steady(s);
        t = say('thermal_m_node', p.name, about(p.lo(k)), about(p.hi(k)), about(limits.(g{1})));
        if s == A.hot && p.hi(k) > p.lo(k)
            t = strcat(t, {' '}, say('thermal_range_95', about(A.most(k), 'up')));
        end
        if strcmp(M.part{k}, 'feed')
            t = say('thermal_m_feed');
        elseif startsWith(M.part{k}, 'planet_rollers') && strcmp(g{1}, 'bearing')
            t = strcat(t, {' '}, say('thermal_m_bias'));
        elseif any(strcmp(g{1}, {'gear', 'ring'})) && startsWith(M.part{k}, {'sun', 'ring'})
            q = known(known.part == regexp(M.part{k}, '^(sun|ring)', 'match', 'once'), :);
            if ~q.inside && q.difference > 0
                t = strcat(t, {' '}, say('thermal_m_hot', round(q.difference)));
            end
        end
        rows(end + 1) = gbd.calc.row(sprintf('T%d', k), M.label(k, :), sprintf('T_{%d}', k), T, '°C', t, ...
            'Changenet, Ville, Velex, Gear Technology 01-02/2016'); %#ok<AGROW>
    end
end
SOURCE = struct('backlash', 'turboprop-from-turboshaft, tl_backlash.m', 'play', 'JTEKT, Bearing knowledge 10-2', ...
    'inner_fit', 'NSK, CAT. No. E728h, 3.3', 'outer_fit', 'NSK, CAT. No. E728h, 3.3', 'seat', 'NSK, CAT. No. E728h, 3.4', ...
    'float', 'NSK, CAT. No. E728h, 12.6');
SYMBOL = struct('backlash', 'j_{%d}', 'play', 'S_{%d}', 'inner_fit', 'I_{i,%d}', 'outer_fit', 'G_{o,%d}', 'seat', 'I_{l,%d}', ...
    'float', 's_{%d}');
for k = 1:numel(A.item)
    q = A.item(k);
    if ~isfinite(q.mid.value)
        continue
    end
    rows(end + 1) = gbd.calc.row(sprintf('%s%d', q.kind, q.k), say(['thermal_row_' q.kind], q.name), ...
        sprintf(SYMBOL.(q.kind), q.k), q.mid.value, q.mid.unit, ...
        say('thermal_m_item', q.whenMid, about(q.bad.value), q.bad.unit, q.when), SOURCE.(q.kind)); %#ok<AGROW>
end
for q = A.scuff
    rows(end + 1) = gbd.calc.row(sprintf('flash%d', q.k), say('thermal_row_flash', q.name), sprintf('T_{f,%d}', q.k), q.f.T, ...
        'K', say('thermal_m_flash', about(q.f.w), about(q.f.v_slide), about(q.f.mu)), ...
        'Errichello, Gear Technology 05-06/1991; ISO/TS 6336-20:2022'); %#ok<AGROW>
    rows(end + 1) = gbd.calc.row(sprintf('contact%d', q.k), say('thermal_row_contact', q.name), sprintf('T_{B,%d}', q.k), ...
        q.mid, '°C', say('thermal_m_contact', gbd.calc.shared.percent(q.risk(1)), about(q.hi), gbd.calc.shared.percent(q.risk(2))), ...
        'Wink, Gear Technology 11-12/2012'); %#ok<AGROW>
end
p = A.steady(1);
rows(end + 1) = gbd.calc.row('Q_loss', say('thermal_row_loss'), 'P_V', p.losses.P_loss, 'W', say('thermal_m_loss', p.name), ...
    'gbd.calc.efficiency');
cause = {'mesh', 'load', 'drag', 'wind', 'film'};
letter = {'d', 'y', 's', 'h', 'f'};
Q = sum(p.losses.Q, 1);
for k = find(Q > 0)
    rows(end + 1) = gbd.calc.row(['Q_' cause{k}], say('thermal_row_cause', say(['thermal_fig_heat_' cause{k}])), ...
        sprintf('Q_{%s}', letter{k}), Q(k), 'W', say('thermal_m_cause', p.name), 'gbd.calc.efficiency'); %#ok<AGROW>
end
rows(end + 1) = gbd.calc.row('w_oil', say('thermal_row_w'), 'w', A.w, 'W/K', say('thermal_m_w', p.name), 'gbd.calc.lube');
rows(end + 1) = gbd.calc.row('Q_oil', say('thermal_row_oil'), 'q_{oil}', 100 * A.toOil, '%', say('thermal_m_oil', p.name), ...
    'Handschuh, Kilmain, Gear Technology 05-06/2007');

% ---------------------------------------------------------------- headline, summary, drawings
[h, main] = headlineOf(A);
if ~isempty(main)                           % what the clearance of the headline is made of
    symbol = {'S_0', 'S_i', 'S_{\Delta}', 'S_w', 'S_a', 'S_n'};
    if strcmp(main.kind, 'backlash')
        symbol = {'j_{20}', '\Delta j_0', '\Delta j_1', '\Delta j_2', '\Delta j_3'};
    end
    sense = [1, -ones(1, 5) * (1 - 2 * strcmp(main.kind, 'backlash'))];
    for k = 1:numel(main.mid.terms)
        t = main.mid.terms(k);
        rows(end + 1) = gbd.calc.row(sprintf('term%d', k), {t.label_tr, t.label_en}, symbol{k}, sense(k) * t.value, ...
            main.mid.unit, say(['thermal_m_term_' main.kind], main.name), SOURCE.(main.kind)); %#ok<AGROW>
    end
end
out = result(gbd.calc.shared.headline(h.label, h.value, h.unit, checks, {'min', 0}), {'', ''}, rows, checks, warnings, figures);
p = A.steady(A.hot);
T = p.mid;
T(~ismember(M.group, {'gear', 'ring', 'bearing', 'shaft', 'case'})) = -Inf;
[hottest, which] = max(T);
t = strcat(say(['thermal_summary_' gbd.calc.shared.overallState(checks)]), {' '}, ...
    say('thermal_summary', M.label(which, :), about(hottest), about(A.most(which)), about(p.hi(which)), p.name, about(p0(A))));
if ~isempty(main)
    t = strcat(t, {' '}, say(['thermal_summary_' main.kind], main.name));
end
[out.summary_tr, out.summary_en] = t{:};
out.figures = {@(ax, lang) drawMap(ax, lang, M, A), @(ax, lang) drawRange(ax, lang, M, A, limits), ...
    @(ax, lang) drawHeat(ax, lang, M, A), @(ax, lang) drawStart(ax, lang, M, A), @(ax, lang) drawPlay(ax, lang, A)};
out.data = @() dataOf(M, A);
out.play = playOf(M, A, in);

    function [c, w] = itemCheck(id, item)
        % The check of all things of one kind by the worst of them, and its warning.
        w = gbd.calc.warn();
        name = say(['thermal_check_' id]);
        if isempty(item)
            why = say(['thermal_reason_none_' KIND.(id)]);
            hit = intersect(bad, {'pairs', 'bearings', 'shafts'});
            if ~isempty(hit)
                why = say('thermal_reason_inputs', names(hit, label));
            end
            c = gbd.calc.check(id, name, 'not_evaluated', NaN, NaN, UNIT.(id), why);
            return
        end
        rank = struct('finding', 1, 'unsure', 2, 'not_evaluated', 3, 'pass', 4);
        r = cellfun(@(s) rank.(s), {item.state});
        spare = [item.spare];
        spare(isnan(spare)) = Inf;
        [~, order] = sortrows([r(:), spare(:)]);
        one = item(order(1));
        v = one.bad;
        state = one.state;
        msg = {v.msg_tr, v.msg_en};
        act = {v.action_tr, v.action_en};
        if strcmp(state, 'finding')
            v = one.mid;
            msg = strcat({v.msg_tr, v.msg_en}, {' '}, one.whenMid);
            act = {v.action_tr, v.action_en};
        elseif strcmp(state, 'unsure')
            state = 'finding';
            msg = strcat({v.msg_tr, v.msg_en}, {' '}, say('thermal_unsure_item', about(one.mid.value), v.unit, ...
                M.label(one.node, :)));
        else
            msg = strcat(msg, {' '}, one.when);
        end
        range = {'', ''};
        if ~any(isnan(one.range))
            range = strcat({' '}, say('thermal_range_item', about(one.range(1), 'down'), about(one.range(2), 'up'), v.unit));
        end
        limit = v.limit;
        if strcmp(id, 'outer_fit') && strcmp(one.state, 'pass') && v.value > limit
            limit = NaN;                    % a ring that is held may be loose
            msg = say('thermal_outer_held', one.name, about(v.value));
        end
        msg = strcat(msg, range);
        c = gbd.calc.check(id, name, state, v.value, limit, v.unit, msg);
        if strcmp(state, 'pass')
            return
        end
        alike = item(strcmp({item.state}, one.state) & 1:numel(item) ~= order(1));
        if ~isempty(alike)
            t = cat(1, alike.name);
            msg = strcat(msg, {' '}, say('thermal_alike', {strjoin(t(:, 1), ', '), strjoin(t(:, 2), ', ')}));
        end
        field = struct('play', 'brg_class', 'backlash', 'pairs', 'inner_fit', 'bearings', 'outer_fit', 'liner_mm', ...
            'liner', 'liner_pm', 'float', 'room_mm');
        if strcmp(id, 'play')
            act = strcat(act, {' '}, classAdvice(M, item, in.brg_class));
        elseif strcmp(id, 'outer_fit') && strcmp(state, 'finding')
            act = say('thermal_outer_action', label.liner_mm, label.ring_held);
        end
        w = gbd.calc.warn(['thermal_' id], field.(id), 'warning', msg, strtrim(act));
    end

    function [c, w] = scuffCheck(all)
        % The scuffing of all pairs by the worst of them: a pair that fails, then one that is not
        % certain, then one that cannot be judged, then the hottest.
        w = gbd.calc.warn();
        name = say('thermal_check_scuffing');
        if isempty(all)
            why = say('thermal_reason_none_scuffing');
            if any(strcmp(bad, 'pairs'))
                why = say('thermal_reason_inputs', label.pairs);
            end
            c = gbd.calc.check('scuffing', name, 'not_evaluated', NaN, NaN, '°C', why);
            return
        end
        q = gbd.calc.thermal.worstTeeth(all);
        if strcmp(q.state, 'not_evaluated')
            c = gbd.calc.check('scuffing', name, 'not_evaluated', NaN, NaN, '°C', say('thermal_reason_flash', q.name));
            return
        end
        more = strcat({' '}, say('thermal_range_heat', about(q.lo, 'down'), about(q.hi, 'up')));
        if ~isnan(q.most)
            more = strcat(more, {' '}, say('thermal_range_95', about(q.most, 'up')));
        end
        switch q.state
            case 'pass'
                c = gbd.calc.check('scuffing', name, 'pass', q.hi, q.limit, '°C', ...
                    strcat(say('thermal_pass_scuffing', q.name, about(q.hi, 'up'), about(q.limit, 'down'), q.when), more));
                return
            case 'finding'
                text = say('thermal_finding_scuffing', q.name, about(q.mid, 'up'), about(q.mean, 'down'), q.when);
                c = gbd.calc.check('scuffing', name, 'finding', q.mid, q.mean, '°C', strcat(text, more));
            case 'unsure'
                text = say('thermal_unsure_scuffing', q.name, about(q.mid), about(q.mean, 'down'), about(q.hi, 'up'), ...
                    about(q.limit, 'down'), M.label(q.node, :));
                c = gbd.calc.check('scuffing', name, 'finding', q.hi, q.limit, '°C', strcat(text, more));
        end
        own = label;
        [own.mn_mm, own.b_mm, own.Tb_C, own.film_oil] = ...
            deal(say('film_in_mn_mm'), say('film_in_b_mm'), label.Tin_C, label.thermal_oil);
        [act, change] = gbd.calc.film.advice(gbd.calc.film.changes(q.mesh, char(in.thermal_oil), q.T_oil, q.T_teeth, q.T_S), own, ...
            q.T_teeth(2), q.limit, q.f.T);
        field = 'pairs';
        if any(strcmp(change, {'finish', 'together'}))
            field = 'Ra_um';
        elseif strcmp(change, 'relief')
            field = 'tip_relief';
        elseif strcmp(change, 'oil')
            field = 'Tin_C';
        elseif any(strcmp(change, {'ep', 'all'}))
            field = 'thermal_oil';
        elseif strcmp(change, 'teeth')
            field = 'flow_pct';
        end
        w = gbd.calc.warn('thermal_scuffing', field, 'warning', strcat(text, more), act);
    end

    function [c, w] = heatCheck(id, q)
        % The check of a temperature against its limit, at its worst place.
        w = gbd.calc.warn();
        name = say(['thermal_check_' id]);
        if isempty(q)
            why = say(['thermal_reason_none_' id]);
            c = gbd.calc.check(id, name, 'not_evaluated', NaN, NaN, '°C', why);
            return
        end
        more = {'', ''};
        if strcmp(id, 'bearing_temp') && startsWith(M.part{q.node}, 'planet_rollers')
            more = strcat({' '}, say('thermal_bias_added'));
        end
        if ~isnan(q.most)
            more = strcat({' '}, say('thermal_range_95', about(q.most, 'up')), more);
        end
        more = strcat({' '}, say('thermal_range_heat', about(q.lo, 'down'), about(q.hi, 'up')), more);
        if isnan(q.hi) || isnan(q.limit)
            c = gbd.calc.check(id, name, 'not_evaluated', NaN, NaN, '°C', say(['thermal_reason_none_' id]));
            return
        end
        if q.hi <= q.limit
            c = gbd.calc.check(id, name, 'pass', q.hi, q.limit, '°C', strcat(say(['thermal_pass_' id], q.name, ...
                about(q.hi, 'up'), q.when), more));
            return
        end
        over = q.hi - q.limit;
        if q.mid > q.limit
            msg = strcat(say(['thermal_finding_' id], q.name, about(q.mid, 'up'), about(q.limit, 'down'), q.when), more);
            c = gbd.calc.check(id, name, 'finding', q.mid, q.limit, '°C', msg);
        else
            msg = say('thermal_unsure_heat', q.name, about(q.mid), about(q.hi, 'up'), about(q.limit, 'down'), M.label(q.node, :));
            msg = strcat(msg, {' '}, say(['thermal_why_' id]), more);
            c = gbd.calc.check(id, name, 'finding', q.hi, q.limit, '°C', msg);
        end
        most = floor(in.Tin_C - over / max(A.follow(q.node), 0.1));
        act = say('thermal_cooler', label.Tin_C, most, about(A.gain(q.node)));
        field = 'Tin_C';
        if most <= in.Tair_C                % colder than the air that cools it
            act = say('thermal_cooler_air', about(in.Tair_C), about(A.gain(q.node)), label.flow_pct);
            field = 'flow_pct';
        end
        if strcmp(id, 'bearing_temp')
            act = strcat(act, {' '}, say('thermal_action_bearing_temp'));
        end
        w = gbd.calc.warn(['thermal_' id], field, 'warning', msg, act);
    end
end

function x = p0(A)
% The oil in the sump at the hottest steady point.
x = max(arrayfun(@(p) p.mid(strcmp(p.node, 'sump')), A.steady));
end

function out = result(h, summary, rows, checks, warnings, figures)
out = struct('headline', h, 'summary_tr', summary{1}, 'summary_en', summary{2}, 'rows', rows, 'checks', checks, ...
    'warnings', warnings, 'figures', {figures}, 'zero_load', false);
end

function t = names(ids, label)
% The names of inputs in both languages, one after the other.
ids = unique(ids, 'stable');
t = {strjoin(cellfun(@(id) label.(id){1}, ids, 'UniformOutput', false), ', '), ...
    strjoin(cellfun(@(id) label.(id){2}, ids, 'UniformOutput', false), ', ')};
end

function p = playOf(M, A, in)
% What gbd.size.running reads: of every bearing its number, type and bore, the clearance used up
% at the worst corner, the moment of it {tr, en}, its smallest and largest one [µm], and per operating point the torque
% and the speed as shares, the middle temperatures of inner ring, rollers and outer ring [°C] and
% the largest clearance it can have there [µm]. hold is what is left of the interference of its inner ring at
% the worst corner [µm], negative when the ring is loose there, NaN without an inner ring.
p = struct('k', {}, 'type', {}, 'd', {}, 'hold', {}, 'needed', {}, 'when', {}, 'S0', {}, 'f_T', {}, 'f_n', {}, 'T', {}, 'most', {});
share = struct('takeoff', in.top_pct / 100, 'continuous', 1, 'cruise', in.cruise_pct / 100, 'idle', in.idleT_pct / 100);
state = {A.steady.state};
f_T = cellfun(@(s) share.(s), state).';
f_n = 1 - (1 - in.idlen_pct / 100) * strcmp(state, 'idle').';
T = cat(2, A.steady.mid).';
for q = A.item(strcmp({A.item.kind}, 'play'))
    b = M.bearings(q.k);
    hold = NaN;
    ring = A.item(strcmp({A.item.kind}, 'inner_fit') & [A.item.k] == q.k);
    if ~isempty(ring)
        hold = ring.bad.value;
    end
    p(end + 1) = struct('k', q.k, 'type', char(b.type), 'd', b.d_mm, 'hold', hold, 'needed', q.needed, 'when', {q.when}, 'S0', q.S0, 'f_T', f_T, ...
        'f_n', f_n, 'T', T(:, [b.ni, b.nw, b.no]), 'most', q.most); %#ok<AGROW>
end
end

function t = classAdvice(M, item, class)
% The first clearance class whose smallest clearance is enough for every rolling bearing; no
% words where all bearings have a clearance of their own.
item = item(arrayfun(@(q) ~strcmp(M.bearings(q.k).type, 'film') && isnan(M.bearings(q.k).Slo_um), item));
t = {'', ''};
if isempty(item)
    return
end
for c = {'CN', 'C3', 'C4'}
    ok = ~strcmp(c{1}, class);
    for q = item
        b = M.bearings(q.k);
        kind = 'roller';
        if strcmp(b.type, 'ball')
            kind = 'four_point';
        end
        S0 = gbd.therm.clearance(kind, b.d_mm, c{1});
        ok = ok && S0(1) > q.needed;
    end
    if ok
        t = say('thermal_class_enough', say(['choice_brg_class_' c{1}]));
        return
    end
end
t = say('thermal_class_none');
end

function [h, main] = headlineOf(A)
% The clearance left in the bearing or gear pair that has used up most of its own.
main = [];
h = struct('label', {say('thermal_headline_none')}, 'value', NaN, 'unit', 'µm');
item = A.item(ismember({A.item.kind}, {'play', 'backlash'}));
left = [item.left];
if isempty(left) || all(isnan(left))
    return
end
[~, k] = min(left);
main = item(k);
v = main.bad;
if strcmp(main.state, 'finding')            % as the check gives it
    v = main.mid;
end
h = struct('label', {say(['thermal_headline_' main.kind])}, 'value', v.value, 'unit', v.unit);
end

function t = about(x, way)
% x to three significant digits in both languages, rounded the way given.
if nargin < 2
    way = 'nearest';
end
t = {gbd.ui.fmt(x, 'tr', 'Significant', 3, 'Round', way), gbd.ui.fmt(x, 'en', 'Significant', 3, 'Round', way)};
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
