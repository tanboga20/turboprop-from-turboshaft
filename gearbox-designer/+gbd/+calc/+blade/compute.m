function out = compute(in)
%COMPUTE The propeller blade calculator: a blade for the engine and what it does in flight.
%   out = gbd.calc.blade.compute(in) follows the calculator contract (gbd.calc.validateOut) for
%   the inputs in of gbd.calc.blade.spec. The blade is either calculated by the app
%   (gbd.blade.propose) or that of a propeller NACA measured (gbd.blade.form), gbd.calc.blade.solve.
%   The headline is its efficiency in the main use. Rows: in every flight point the thrust, the
%   efficiency, the blade angle and the speed and Mach number of the tip; the size of the blade;
%   its mass and inertia; the loads at the hub; and how far the calculation lies from
%   propellers measured in the wind tunnel (gbd.blade.accuracy).
%
%   Checks: power (the blade can take the power of the engine in every point), width (a calculated
%   blade is not wider than blades are made: its activity factor), tip (the tip Mach
%   number stays below the limit), stress (the steady stress stays below a quarter of the
%   strength; not for a composite blade; a hollow one can fail but never pass,
%   gbd.blade.body: below the limit it is not evaluated, ANSYS must tell) and, with the mass
%   and the lift over drag of the aircraft, thrust (it reaches the thrust needed in climb, cruise
%   and loiter). Warnings: a missing flight point, the finding of each check, the wall of a hollow
%   blade, and notes on sections outside the measured data, on a test propeller with another
%   number of blades and on a span that is missing.
%   out.next leads to the page that solves the blade in ANSYS. Every text comes from
%   data/strings/blade.csv.

S = gbd.calc.blade.spec();
label = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
end
[warnings, bad] = gbd.calc.shared.checkInputs(in, S, setdiff({S.inputs.id}, gbd.calc.blade.unused(in), 'stable'));
given = @(id) isfield(in, id) && isnumeric(in.(id)) && isscalar(in.(id)) && isfinite(in.(id));
word = @(id, w) isfield(in, id) && isequal(char(string(in.(id))), w);

% a use without its speed, a loiter without its power, a mission without shares
wants = {'climb', 'bl_up_V'; 'loiter', 'bl_lo_V'};
for k = 1:2
    if word('bl_use', wants{k, 1}) && ~given(wants{k, 2}) && ~any(strcmp(bad, wants{k, 2}))
        miss(wants{k, 2}, say('blade_use_msg', label.(wants{k, 2})));
    end
end
if given('bl_lo_V') && ~given('bl_lo_P') && ~any(strcmp(bad, 'bl_lo_P'))
    miss('bl_lo_P', say('blade_loiter_msg'));
end
if word('bl_use', 'mixed') && isempty(bad)
    t = in.bl_cr_t + given('bl_up_V') * in.bl_up_t + given('bl_lo_V') * in.bl_lo_t;
    if t <= 0
        miss('bl_cr_t', say('blade_share_msg'));
    end
end

% ---------------------------------------------------------------- the blade
s = [];
why = inputReason(bad, {S.inputs.id}, label);
[eta, power, wide, tip, stress, limit, margin] = deal(NaN);
WIDEST = 230;                       % activity factor of a blade; USAAMRDL TR-73-34A, PDF p. 47
if isempty(bad)
    s = gbd.calc.blade.solve(in);
    [p, P] = deal(s.points, s.P);
    R = P.R;
    names = arrayfun(@(q) say(['blade_point_' q.id]), p, 'UniformOutput', false);
    power = 100 * min([1, [R.P] ./ [p.P]]);
    if all([R.found])
        [power, eta] = deal(100, 100 * P.mean);
    end
    [tip, iTip] = max([R.tipMach]);
    if ~isnan(P.body.sigmaMax) && ~strcmp(in.bl_material, 'glass')
        [stress, limit] = deal(P.body.sigmaMax, P.body.limit(1));
    end
    [margin, iNeed] = min([R.T] ./ [p.need]);
    wide = gbd.blade.activity(P.B);
end

% ---------------------------------------------------------------- checks
checks = gbd.calc.check();
checks(end + 1) = gbd.calc.shared.limitCheck('power', say('blade_check_power'), power, 100, '%', 'min', why);
if word('bl_way', 'own')
    checks(end + 1) = gbd.calc.shared.limitCheck('width', say('blade_check_width'), wide, WIDEST, '–', 'max', why);
end
checks(end + 1) = gbd.calc.shared.limitCheck('tip', say('blade_check_tip'), tip, value('bl_M_max'), '–', 'max', why);
if ~word('bl_material', 'glass')
    checks(end + 1) = gbd.calc.shared.limitCheck('stress', say('blade_check_stress'), stress, limit, 'MPa', 'max', why);
    if strcmp(checks(end).state, 'pass') && P.body.hollow
        t = say('blade_hollow_open');
        checks(end).state = 'not_evaluated';
        checks(end).reason_tr = [checks(end).reason_tr ' ' t{1}];
        checks(end).reason_en = [checks(end).reason_en ' ' t{2}];
    end
end
if given('bl_m_kg') && given('bl_LD')
    none = why;
    if isempty(none)
        none = say('blade_reason_need');
    end
    checks(end + 1) = gbd.calc.shared.limitCheck('thrust', say('blade_check_thrust'), margin, 1, '–', 'min', none);
end

% ---------------------------------------------------------------- warnings on the result
failed = {checks(strcmp({checks.state}, 'finding')).id};
if any(strcmp(failed, 'power'))
    [~, k] = min([R.P] ./ [p.P]);
    add('blade_power', 'bl_blades', 'warning', say('blade_power_msg', names{k}, short(R(k).P / 1000), p(k).P / 1000));
end
if any(strcmp(failed, 'width'))
    add('blade_width', 'bl_blades', 'warning', say('blade_width_msg', short(wide, WIDEST), short(WIDEST)));
end
if any(strcmp(failed, 'tip'))
    add('blade_tip', 'bl_D_m', 'warning', say('blade_tip_msg', names{iTip}, short(tip, in.bl_M_max), in.bl_M_max));
end
if any(strcmp(failed, 'stress'))
    add('blade_stress', 'bl_material', 'warning', say('blade_stress_msg', short(stress, limit), short(limit)));
end
if ~isempty(s) && P.body.hollow
    warnings(end + 1) = gbd.calc.warn('blade_hollow', 'bl_material', 'warning', say('blade_hollow_msg'), ...
        say('blade_hollow_action', say('blade_next')));
end
if any(strcmp(failed, 'thrust'))
    add('blade_thrust', 'bl_D_m', 'warning', say('blade_thrust_msg', names{iNeed}, short(R(iNeed).T), short(p(iNeed).need)));
end
if ~isempty(s)
    [most, k] = max([R.outShare]);
    if ~gbd.blade.trusted(most)
        A = gbd.blade.accuracy(P.B.family);                      % how NACA's propeller fared there
        what = say('blade_outside_msg', names{k}, short(100 * most));
        if most > A.deepest + 0.01
            fared = say('blade_outside_unknown');
        elseif A.hiOut > -A.loOut
            fared = say('blade_outside_more', short(A.hiOut));
        else
            fared = say('blade_outside_less', short(-A.loOut));
        end
        add('blade_outside', ['bl_' part(p(k).id) '_V'], 'info', strcat(what, {' '}, fared));
    end
    tested = struct('clark', [3 4], 'high', 2);
    if ~word('bl_way', 'own') && ~ismember(in.bl_blades, tested.(char(in.bl_way)))
        add('blade_number', 'bl_blades', 'info', say(['blade_number_msg_' char(in.bl_way)], sprintf('%d', in.bl_blades)));
    end
    if given('bl_m_kg') && given('bl_LD') && ~given('bl_span_m') && numel(p) > 2
        add('blade_span', 'bl_span_m', 'info', say('blade_span_msg'));
    end
end

% ---------------------------------------------------------------- result rows
rows = gbd.calc.row();
if ~isempty(s)
    QPROP = 'Drela, QPROP 2006, (17)–(32)';
    addRow('eta', {}, '\eta', eta, '%', say(['blade_m_mean_' char(in.bl_use)]), QPROP);
    for k = 1:numel(p)
        n = part(p(k).id);
        i = sprintf('%d', find(strcmp({'to', 'up', 'cr', 'lo'}, n)));
        at = @(key) say(['blade_row_' key], names{k});
        method = say('blade_m_point');
        if ~R(k).found
            method = say('blade_m_not_found');
        end
        addRow(['T_' n], at('T'), ['T_{' i '}'], R(k).T, 'N', method, QPROP);
        addRow(['need_' n], at('need'), ['T_{n' i '}'], p(k).need, 'N', say('blade_m_need'), '–');
        addRow(['eta_' n], at('etap'), ['\eta_{' i '}'], 100 * R(k).eta, '%', say('blade_m_eta'), QPROP);
        addRow(['beta_' n], at('beta'), ['\beta_{' i '}'], R(k).beta75, '°', say('blade_m_beta'), QPROP);
        addRow(['v_' n], at('v'), ['v_{' i '}'], hypot(p(k).V, pi * in.bl_D_m * p(k).rpm / 60), 'm/s', say('blade_m_v'), '–');
        addRow(['M_' n], at('M'), ['M_{' i '}'], R(k).tipMach, '–', say('blade_m_M'), 'ISO 2533');
    end
    [B, G] = deal(P.B, P.body);
    x = B.r / (B.D / 2);
    addRow('cl', {}, 'c_{l}', P.cl, '–', say(['blade_m_cl_' P.clBy]), 'Drela, QPROP 2006, (77)–(80)');
    addRow('c75', {}, 'c_{75}', 1000 * interp1(x, B.c, 0.75), 'mm', say('blade_m_width'), '–');
    addRow('cmax', {}, 'c_{max}', 1000 * max(B.c), 'mm', say('blade_m_width'), '–');
    addRow('tc75', {}, '(t/c)_{75}', 100 * interp1(x, B.tc, 0.75), '%', say(['blade_m_tc_' char(in.bl_way)]), 'NACA TR 640, TN 2881');
    addRow('twist', {}, '\Delta\beta', B.beta(1) - B.beta(end), '°', say('blade_m_twist'), '–');
    addRow('AF', {}, 'AF', G.activity, '–', say('blade_m_AF'), 'NACA TR 640');
    WEIGHT = 'USAAMRDL TR-73-34B';
    addRow('m1', {}, 'm_{b}', G.mass, 'kg', say('blade_m_mass'), WEIGHT);
    addRow('m', {}, 'm_{p}', G.propeller, 'kg', say('blade_m_propeller'), [WEIGHT ', PDF p. 59']);
    addRow('Ip', {}, 'I_{p}', G.Ip, 'kg·m²', say('blade_m_Ip'), '–');
    addRow('F', {}, 'F_{c}', G.force / 1000, 'kN', say('blade_m_F'), '–');
    addRow('Mb', {}, 'M_{b}', G.moment, 'N·m', say('blade_m_Mb'), '–');
    Q = R(1).Q;
    if R(1).found                   % the angle is searched until it takes the engine's power
        Q = p(1).P / (p(1).rpm * pi / 30);
    end
    addRow('Q', {}, 'Q_{1}', Q, 'N·m', say('blade_m_Q'), '–');
    how = 'blade_m_sigma_solid';
    if G.hollow
        how = 'blade_m_sigma_hollow';
    end
    addRow('sigma', {}, '\sigma_{max}', stress, 'MPa', say(how), [WEIGHT ', PDF p. 251']);
    A = gbd.blade.accuracy(B.family);
    source = struct('clarky', 'NACA TR 642, Fig. 42a', 'naca16', 'NACA TN 2881, Fig. 7');
    count = @(key, n) say(['blade_m_' key], sprintf('%d', n));
    addRow('acc_T', {}, '\Delta T', A.meanN, '%', count('acc_T', A.normal), source.(B.family));
    addRow('acc_lo', {}, '\Delta T_{min}', A.lo, '%', count('acc_lo', A.points), source.(B.family));
    addRow('acc_hi', {}, '\Delta T_{max}', A.hi, '%', count('acc_hi', A.points), source.(B.family));
    addRow('acc_eta', {}, '\Delta\eta', 100 * A.etaN, '%', count('acc_eta', A.normal), source.(B.family));
end

% ---------------------------------------------------------------- headline, summary, drawings
out.headline = gbd.calc.shared.headline(say('blade_headline'), eta, '%', checks);
if isempty(s)
    t = say('blade_summary_none', why);
elseif ~all([R.found])
    t = say('blade_summary_power');
else
    i = find(strcmp({p.id}, 'cruise'));
    t = say(['blade_summary_' char(in.bl_way)], sprintf('%d', in.bl_blades), short(in.bl_D_m), ...
        short(R(1).T), short(R(i).T), short(100 * R(i).eta), short(G.propeller));
end
out.summary_tr = t{1};
out.summary_en = t{2};
out.rows = rows;
out.checks = checks;
out.warnings = warnings;
out.figures = {};
out.zero_load = false;
if ~isempty(s)
    out.figures = {@(ax, lang) drawBlade(ax, lang, s), ...
        @(ax, lang) drawThrust(ax, lang, s, in), ...
        @(ax, lang) drawMeasured(ax, lang, P.B.family)};
    if ~isempty(s.ask) && all([R.found])
        out.figures{end + 1} = @(ax, lang) drawChoices(ax, lang, s);
    end
    out.next = struct('tool', 'cad.flow', 'text', 'blade_next', 'tip', 'blade_tip_next');
    if R(strcmp({p.id}, 'cruise')).found
        out.cad = @() gbd.blade.cadPlan(s, '');     % the blade at its angle in cruise
    end
end

    function addRow(id, text, symbol, x, unit, method, source)
        % A result row, kept only when its value is a number.
        if ~(isscalar(x) && isfinite(x))
            return
        end
        if isempty(text)
            text = say(['blade_row_' id]);
        end
        rows(end + 1) = gbd.calc.row(id, text, symbol, x, unit, method, source);
    end

    function add(code, field, severity, message)
        warnings(end + 1) = gbd.calc.warn(code, field, severity, message, say([code '_action'], label.(field)));
    end

    function miss(id, message)
        % An input the choices of the user need although it may be empty otherwise.
        warnings(end + 1) = gbd.calc.warn('blade_missing', id, 'warning', message, say('blade_missing_action', label.(id)));
        bad{end + 1} = id;
    end

    function x = value(id)
        x = NaN;
        if given(id)
            x = in.(id);
        end
    end
end

function n = part(id)
% The short name of a flight point in the ids of the inputs and rows.
n = struct('takeoff', 'to', 'climb', 'up', 'cruise', 'cr', 'loiter', 'lo').(id);
end

function why = inputReason(bad, ids, label)
% The reason {tr, en} of a check that needs the inputs ids, naming those at fault; {} when none is.
hit = ids(ismember(ids, bad));
why = {};
if isempty(hit)
    return
end
tr = strjoin(cellfun(@(id) label.(id){1}, hit, 'UniformOutput', false), ', ');
en = strjoin(cellfun(@(id) label.(id){2}, hit, 'UniformOutput', false), ', ');
why = say('blade_reason_inputs', {tr, en});
end

function t = short(varargin)
t = gbd.calc.shared.short(varargin{:});
end

function t = say(key, varargin)
% A dictionary text in both languages ({tr, en}), filled (gbd.calc.shared.say).
t = gbd.calc.shared.say(key, varargin{:});
end
