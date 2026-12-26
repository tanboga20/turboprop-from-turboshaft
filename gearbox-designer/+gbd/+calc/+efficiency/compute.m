function out = compute(in)
%COMPUTE The efficiency and heat calculator: the losses of the meshes, bearings and turning
%   gears of a gearbox, its efficiency and the heat into its oil.
%   out = gbd.calc.efficiency.compute(in) follows the calculator contract
%   (gbd.calc.validateOut) for the inputs in of gbd.calc.efficiency.spec. The model is that
%   of gbd.calc.efficiency.designLosses, item by item (meshLoss, bearingLoss, windageLoss).
%   The headline is the efficiency 1 - P_loss/P_in [%].
%
%   Checks: eps_min and eps_max (every transverse contact ratio within 1 and 2, the range of
%   the gear loss factor), losses (the losses at most the input power). A check whose inputs
%   are missing or invalid is not evaluated and names them; a mesh outside the range of the
%   loss factor leaves the losses and the efficiency not evaluated, and so does an input
%   power of zero. Warnings: a row of a table that describes no gear or bearing, a mesh
%   that carries more than the input power by over 2 % (the teeth of a design give speeds
%   up to about 1 % off its nominal ratios), and notes when a mesh carries less than a
%   fifth of it (assumption of the app; a sun mesh carries 1 - 1/i of the power of its
%   stage) and when a mesh lies outside the tests of Fernandes et al. (2015). Rows of the
%   same teeth, module and speed are paths of one mesh: their power is added.
%   Every text comes from data/strings/efficiency.csv. A sentence gives a value with three
%   digits (gbd.calc.shared.short), the tables give it in full.

MORE = 1.02;                % share of the input power above which a mesh carries too much
LESS = 0.2;                 % and below which it is noted
V_TESTED = 7;               % m/s, pitch line speed of the tests of Fernandes et al. (2015)

short = @gbd.calc.shared.short;
S = gbd.calc.efficiency.spec();
label = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
end
[warnings, bad] = gbd.calc.shared.checkInputs(in, S);

% ---------------------------------------------------------------- the rows of the tables
rowOk = struct('eff_mesh', @meshOk, 'eff_brg', @(t) isWhole(t.count) & t.dm_mm > 0, ...
    'eff_disc', @(t) isWhole(t.count) & t.d_mm > 0 & t.b_mm > 0);
for d = S.inputs(strcmp({S.inputs.type}, 'table'))
    id = d.id;
    if any(strcmp(bad, id))
        continue
    end
    if ~all(ismember(d.default.Properties.VariableNames, in.(id).Properties.VariableNames))
        k = 1;
    else
        k = find(~all(isfinite(in.(id){:, :}), 2) | ~rowOk.(id)(in.(id)), 1);
    end
    if ~isempty(k)
        warnings(end + 1) = gbd.calc.warn('efficiency_row', id, 'warning', ...
            say('efficiency_row_msg', label.(id), k), say(['efficiency_row_action_' id], k)); %#ok<AGROW>
        bad{end + 1} = id; %#ok<AGROW>
    end
end

% ---------------------------------------------------------------- the losses
X = struct('P', NaN, 'mesh', [], 'bearing', [], 'disc', []);
D = [];
detail = {};
[eps_min, eps_max] = deal(NaN);
if ~any(strcmp(bad, 'eff_mesh'))
    X.mesh = meshesOf(in.eff_mesh);
    e = arrayfun(@(m) real(m.g.eps_alpha), X.mesh);
    [eps_min, eps_max] = deal(min(e), max(e));
end
ALL = {S.inputs.id};
if isempty(bad)
    X.P = 1000 * in.P_kW;
    X.bearing = bearingsOf(in.eff_brg);
    X.disc = discsOf(in.eff_disc);
    oil = gbd.calc.shared.oil(char(in.eff_oil), in.Toil_C);
    op = struct('f_T', in.fT_pct / 100, 'nu', oil.nu, 'eta', oil.eta, 'Ra', in.Ra_um, 'XL', in.XL, ...
        'P_extra_W', in.Pextra_W);
    [D, detail] = evaluate(X, op);
end

% ---------------------------------------------------------------- checks
why = inputReason(bad, ALL, label);
P_loss = NaN;
P_in = NaN;
if ~isempty(D)
    P_in = D.P_in;
    if D.complete
        P_loss = D.P_loss;
    else
        m = D.missing(1);
        why = say('efficiency_reason_item', {m.label_tr, m.label_en}, {m.reason_tr, m.reason_en});
    end
    if ~(P_in > 0)
        why = say('efficiency_reason_zero');
        P_loss = NaN;
    end
end
meshWhy = inputReason(bad, {'eff_mesh'}, label);
if isempty(meshWhy)
    meshWhy = say('efficiency_reason_nomesh');
end
checks = gbd.calc.check();
checks(end + 1) = gbd.calc.shared.limitCheck('eps_min', say('efficiency_check_eps_min'), eps_min, 1, '–', 'min', meshWhy);
checks(end + 1) = gbd.calc.shared.limitCheck('eps_max', say('efficiency_check_eps_max'), eps_max, 2, '–', 'max', meshWhy);
checks(end + 1) = gbd.calc.shared.limitCheck('losses', say('efficiency_check_losses'), P_loss, P_in, 'W', 'max', why);

% ---------------------------------------------------------------- warnings on the result
if strcmp(checks(1).state, 'finding')
    warnings(end + 1) = gbd.calc.warn('efficiency_eps_low', 'eff_mesh', 'warning', ...
        say('efficiency_eps_low_msg', short(eps_min, 1)), say('efficiency_eps_low_action'));
end
if strcmp(checks(2).state, 'finding')
    warnings(end + 1) = gbd.calc.warn('efficiency_eps_high', 'eff_mesh', 'warning', ...
        say('efficiency_eps_high_msg', short(eps_max, 2)), say('efficiency_eps_high_action'));
end
if strcmp(checks(3).state, 'finding')
    warnings(end + 1) = gbd.calc.warn('efficiency_loss_high', 'fT_pct', 'warning', ...
        say('efficiency_loss_high_msg', short(P_loss / 1000, P_in / 1000), short(P_in / 1000, P_loss / 1000)), ...
        say('efficiency_loss_high_action', label.fT_pct, label.P_kW));
elseif ~isempty(D) && ~(P_in > 0)
    field = 'P_kW';
    if in.P_kW > 0
        field = 'fT_pct';
    end
    warnings(end + 1) = gbd.calc.warn('efficiency_no_power', field, 'info', ...
        say('efficiency_no_power_msg'), say('efficiency_no_power_action', label.(field)));
end
if ~isempty(D) && in.P_kW > 0
    through = arrayfun(@(m) m.count * m.T1 * m.n1 * 2 * pi / 60, X.mesh);
    alike = arrayfun(@(m) [m.g.z1, m.g.z2, m.g.mn, double(m.g.internal), m.n1], X.mesh, 'UniformOutput', false);
    [~, ~, group] = unique(vertcat(alike{:}), 'rows');
    shared = accumarray(group, through(:));
    [least, k] = min(shared(group));
    if least < LESS * X.P
        warnings(end + 1) = gbd.calc.warn('efficiency_power_low', 'eff_mesh', 'info', ...
            say('efficiency_power_low_msg', {X.mesh(k).label_tr, X.mesh(k).label_en}, short(least / 1000, in.P_kW), in.P_kW), ...
            say('efficiency_power_low_action'));
    end
    [most, k] = max(through);
    if most > MORE * X.P
        warnings(end + 1) = gbd.calc.warn('efficiency_power', 'P_kW', 'warning', ...
            say('efficiency_power_msg', {X.mesh(k).label_tr, X.mesh(k).label_en}, short(most / 1000, in.P_kW), in.P_kW), ...
            say('efficiency_power_action', label.P_kW, {gbd.ui.fmt(most / 1000, 'tr', 'Significant', 3, 'Round', 'up'), ...
            gbd.ui.fmt(most / 1000, 'en', 'Significant', 3, 'Round', 'up')}));
    end
end
if ~isempty(X.mesh)
    v = max(arrayfun(@(m) pi * m.g.d1 * m.n1 / 60000, X.mesh));
    if v > V_TESTED
        warnings(end + 1) = gbd.calc.warn('efficiency_tested', 'eff_mesh', 'info', ...
            say('efficiency_tested_msg', short(v, V_TESTED), V_TESTED), say('efficiency_tested_action', label.XL));
    end
end

% ---------------------------------------------------------------- result rows
rows = gbd.calc.row();
if ~isempty(D)
    P_of = @(kind) sum([D.items(strcmp({D.items.kind}, kind)).P]);
    total = say('efficiency_m_sum');
    MODEL = 'Fernandes et al. 2015 (Ohlendorf, Schlenk)';
    addRow('P_in', {}, 'P_{in}', P_in, 'W', say('efficiency_m_P_in'), MODEL);
    addRow('P_mesh', {}, 'P_{mesh}', P_of('mesh'), 'W', total, MODEL);
    addRow('P_brg', {}, 'P_{brg}', P_of('bearing'), 'W', total, 'NSK, Schaeffler medias (Palmgren)');
    addRow('P_wind', {}, 'P_{wind}', P_of('windage'), 'W', total, 'NASA TM-83716, (8)');
    if D.complete
        addRow('P_loss', {}, 'P_{loss}', D.P_loss, 'W', say('efficiency_m_total'), MODEL);
        addRow('Q_oil', {}, 'Q_{oil}', D.Q_oil, 'W', say('efficiency_m_Q_oil'), MODEL);
    end
    addRow('eta', {}, '\eta', 100 * D.eta, '%', say('efficiency_m_eta'), MODEL);
    addRow('nu', {}, '\nu', oil.nu, 'mm²/s', {'Walther', 'Walther'}, oil.name);
    addRow('eta_oil', {}, '\eta_{oil}', oil.eta, 'mPa·s', say('efficiency_m_eta_oil'), oil.name);
    for k = 1:numel(detail)
        r = detail{k};
        name = {X.mesh(k).label_tr, X.mesh(k).label_en};
        n = sprintf('%d', k);
        addRow(['eps_' n], say('efficiency_row_eps', name), ['\epsilon_{\alpha,' n '}'], real(X.mesh(k).g.eps_alpha), '–', ...
            say('efficiency_m_eps'), 'ISO 21771-1:2024, (113)');
        addRow(['H_V_' n], say('efficiency_row_H_V', name), ['H_{V,' n '}'], r.H_V, '–', say('efficiency_m_H_V'), 'Fernandes et al. 2015, (2)');
        t = say('efficiency_m_mu');
        [line, v] = gbd.calc.efficiency.meshRange(r.line, r.v_t);
        if line > r.line
            t = strcat(t, {'. '}, say('efficiency_m_mu_line', short(r.line, line), line));
        end
        if v < r.v_t
            t = strcat(t, {'. '}, say('efficiency_m_mu_v', short(r.v_t, v), v));
        end
        addRow(['mu_' n], say('efficiency_row_mu', name), ['\mu_{mz,' n '}'], r.mu_mz, '–', t, 'Fernandes et al. 2015, (13)');
    end
    from = struct('mesh', 'Fernandes et al. 2015, (1)', 'bearing', 'NSK, Schaeffler medias (Palmgren)', ...
        'windage', 'NASA TM-83716, (8)', 'extra', '–');
    for k = 1:numel(D.items)
        t = D.items(k);
        n = sprintf('%d', k);
        addRow(['P_' n], {t.label_tr, t.label_en}, ['P_{' n '}'], t.P, 'W', ...
            say(['efficiency_m_' t.kind], t.count), from.(t.kind));
    end
end

% ---------------------------------------------------------------- headline, summary, drawings
value = NaN;
if strcmp(checks(3).state, 'pass')
    value = 100 * D.eta;
end
out.headline = gbd.calc.shared.headline(say('efficiency_headline'), value, '%', checks);
if ~isnan(value)
    kW = @(kind) short(P_of(kind) / 1000);
    t = say('efficiency_summary', short(value, 100), short(D.P_loss / 1000), kW('mesh'), kW('bearing'), ...
        kW('windage'), kW('extra'), short(D.Q_oil / 1000));
elseif strcmp(checks(3).state, 'finding')
    t = say('efficiency_summary_loss', short(P_loss / 1000, P_in / 1000), short(P_in / 1000, P_loss / 1000));
else
    c = checks(3);
    reason = {c.reason_tr, c.reason_en};
    t = say('efficiency_summary_none', reason);
end
out.summary_tr = t{1};
out.summary_en = t{2};
out.rows = rows;
out.checks = checks;
out.warnings = warnings;
out.figures = {};
out.zero_load = ~isempty(D) && ~(P_in > 0);
if ~isnan(value)
    out.figures = {@(ax, lang) drawLosses(ax, lang, D.items), @(ax, lang) drawEfficiency(ax, lang, X, op)};
end

    function addRow(id, part, symbol, x, unit, method, source)
        % A result row, kept only when its value is a number; part names the item it
        % belongs to.
        if ~(isscalar(x) && isfinite(x))
            return
        end
        if isempty(part)
            text = say(['efficiency_row_' id]);
        else
            text = part;
        end
        rows(end + 1) = gbd.calc.row(id, text, symbol, x, unit, method, source);
    end
end

function M = meshesOf(t)
% The meshes of the table, those of count 0 left out, in the form of designData.
M = struct('part', {}, 'label_tr', {}, 'label_en', {}, 'g', {}, 'T1', {}, 'n1', {}, 'count', {});
for k = reshape(find(t.count > 0), 1, [])
    g = gear_geometry(t.z1(k), t.z2(k), t.mn_mm(k), t.beta_deg(k), t.b_mm(k), t.ring(k) == 1, 20);
    x = say('efficiency_item_mesh', k, sprintf('%d/%d', t.z1(k), t.z2(k)));
    M(end + 1) = struct('part', '', 'label_tr', x{1}, 'label_en', x{2}, 'g', g, 'T1', t.T1_Nm(k), ...
        'n1', t.n1_rpm(k), 'count', t.count(k)); %#ok<AGROW>
end
end

function B = bearingsOf(t)
% The bearings of the table, those of count 0 left out, in the form of designData.
B = struct('part', {}, 'label_tr', {}, 'label_en', {}, 'd_m', {}, 'n', {}, 'F_t', {}, 'F_0', {}, ...
    'f0', {}, 'f1', {}, 'count', {}, 'film', {});
for k = reshape(find(t.count > 0), 1, [])
    x = say('efficiency_item_bearing', k, t.dm_mm(k), t.n_rpm(k));
    B(end + 1) = struct('part', '', 'label_tr', x{1}, 'label_en', x{2}, 'd_m', t.dm_mm(k), ...
        'n', t.n_rpm(k), 'F_t', t.Ft_N(k), 'F_0', t.F0_N(k), 'f0', t.f0(k), 'f1', t.f1(k), ...
        'count', t.count(k), 'film', []); %#ok<AGROW>
end
end

function W = discsOf(t)
% The turning gears of the table, those of count 0 left out, in the form of designData.
W = struct('part', {}, 'label_tr', {}, 'label_en', {}, 'd', {}, 'b', {}, 'n', {}, 'count', {});
for k = reshape(find(t.count > 0), 1, [])
    x = say('efficiency_item_disc', k, t.d_mm(k), t.n_rpm(k));
    W(end + 1) = struct('part', '', 'label_tr', x{1}, 'label_en', x{2}, 'd', t.d_mm(k), ...
        'b', t.b_mm(k), 'n', t.n_rpm(k), 'count', t.count(k)); %#ok<AGROW>
end
end

function ok = meshOk(t)
% The rows that describe a gear pair: whole tooth counts, the ring the larger gear by more
% than the planet takes, sizes above zero.
ok = isWhole(t.z1) & isWhole(t.z2) & isWhole(t.count) & t.z1 >= 5 & t.z2 >= 5 & t.mn_mm > 0 ...
    & t.b_mm > 0 & t.beta_deg <= 45 & (t.ring == 0 | (t.ring == 1 & t.z2 > t.z1));
end

function tf = isWhole(x)
tf = x == round(x);
end

function why = inputReason(bad, ids, label)
% The reason {tr, en} of a check that needs the inputs ids, naming those at fault;
% {} when none is.
hit = ids(ismember(ids, bad));
why = {};
if isempty(hit)
    return
end
tr = strjoin(cellfun(@(id) label.(id){1}, hit, 'UniformOutput', false), ', ');
en = strjoin(cellfun(@(id) label.(id){2}, hit, 'UniformOutput', false), ', ');
why = say('efficiency_reason_inputs', {tr, en});
end

function t = say(key, varargin)
% A dictionary text in both languages ({tr, en}), filled (gbd.calc.shared.say).
t = gbd.calc.shared.say(key, varargin{:});
end
