function out = compute(in)
%COMPUTE The bolted joint calculator: the thread dimensions, the assembly preload, the
%   tightening torque and a static check of one bolt of a joint.
%   out = gbd.calc.bolt.compute(in) follows the calculator contract
%   (gbd.calc.validateOut) for the inputs in of gbd.calc.bolt.spec.
%
%   The thread comes from its row of gbd.calc.bolt.tables (pitch, head bearing diameter,
%   clearance hole) and gbd.calc.bolt.thread, the proof strength from the property
%   class (ISO 898-1, its row by the diameter), the friction coefficients from the lower
%   end of the friction class (mu_G = mu_K) or, for 'custom', from muG and muK. The
%   preload and the torque are gbd.calc.bolt.preload's (Springer Handbook of Mechanical
%   Engineering (2021), 15.2.3); D_Km empty is (d_w,min + D_h)/2.
%
%   The static check (the same book, (15.42)-(15.47), (15.58), (15.20)), the joint
%   diagram not computed (Phi and alpha_A are given):
%     F_M,min = F_M/alpha_A, F_S = F_M + Phi F_A, F_0.2 = A_s R_p0.2,
%     F_SA = Phi F_A, F_KR = F_M,min - (1 - Phi) F_A, and in the flange mode
%     F_K,req = 2000 T S_H/(mu_T n D_t) (the torque passed by friction on the bolt
%     circle, with the adhesion safety S_H).
%   Checks: bolt_load (F_SA <= 0.1 R_p0.2 A_s, the book's (15.58), p. 535: the share
%   of the yield force left in service once 90 % is used at assembly), separation
%   (F_KR > 0; axial mode), slip (F_KR >= F_K,req; flange mode). A check whose inputs are at fault is not evaluated
%   and names them. Warnings: bolt_overload (on thread), bolt_separation (on FA_N),
%   bolt_slip (on nb, with the number of bolts needed, when that many heads fit on the
%   bolt circle, n <= pi D_t/d_w; otherwise on thread: a larger thread or class, or the
%   least bolt circle that takes enough bolts), bolt_custom_friction (info, on
%   muG or muK given outside the custom class), bolt_nu_rule (info, on nu other than
%   0.9, the utilisation (15.58) is stated for), bolt_high_preload (info, on nu above
%   0.80: no check depends on it). The row K_eq is the torque coefficient of the
%   shop formula M_A = K F_M d that gives the same torque. The headline is the tightening torque
%   M_A [N·m] of the thread mechanics; the approximate form is a row of its own. The summary
%   gives the torque and the preload and says whether the joint carries its load or what is
%   not enough. A bound of an advice is a round number (gbd.calc.shared.roundBound). Every
%   text comes from data/strings/bolt.csv.

S = gbd.calc.bolt.spec();
label = struct();
def = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
    def.(d.id) = d;
end

% ---------------------------------------------------------------- inputs of the mode
[warnings, bad] = gbd.calc.shared.checkInputs(in, S, {'thread', 'strength_class', 'friction_class', 'bolt_mode'});
ok = @(id) ~any(strcmp(bad, id));
custom = ok('friction_class') && strcmp(char(in.friction_class), 'custom');
flange = ok('bolt_mode') && strcmp(char(in.bolt_mode), 'flange');
own = {};
if custom
    own = {'muG', 'muK'};
end
if flange
    own = [own, {'Tf_Nm', 'nb', 'Dt_mm', 'muT', 'SH'}];
end
[w, more] = gbd.calc.shared.checkInputs(in, S, [{'nu', 'DKm_mm', 'alphaA', 'Phi', 'FA_N'}, own]);
warnings = [warnings, w];
bad = [bad, more];
v = @(id) valueOf(in, id, bad);

% ---------------------------------------------------------------- the tables
[Th, Fr, Cl] = gbd.calc.bolt.tables();
d = NaN;
P = NaN;
dw = NaN;
e = NaN;
Dh = NaN;
if ok('thread')
    row = Th(Th.size == string(in.thread), :);
    [d, P, dw, e, Dh] = deal(row.d, row.P, row.dw_min, row.e_min, row.Dh_medium);
end
Rp02 = NaN;
if ok('thread') && ok('strength_class')
    row = Cl(Cl.class == string(in.strength_class) & Cl.d_lo < d & d <= Cl.d_hi, :);
    Rp02 = row.Rp02;
end
muClass = NaN;
if ok('friction_class') && ~custom
    muClass = Fr.mu_lo(Fr.class == string(in.friction_class));
end
muG = muClass;
muK = muClass;
if custom
    muG = v('muG');
    muK = v('muK');
end

% ---------------------------------------------------------------- preload, torque, forces
t = gbd.calc.bolt.thread(d, P);
DKm = v('DKm_mm');
if isnan(DKm) && ok('DKm_mm')
    DKm = (dw + Dh) / 2;
end
r = gbd.calc.bolt.preload(t, Rp02, v('nu'), muG, muK, DKm);
F_02 = t.As * Rp02;
F_SAlim = 0.1 * F_02;         % the book's (15.58), p. 535
Phi = v('Phi');
FA = v('FA_N');
F_Mmin = r.F_M / v('alphaA');
F_S = r.F_M + Phi * FA;
F_SA = Phi * FA;
F_KR = F_Mmin - (1 - Phi) * FA;
F_Kreq = NaN;
if flange
    F_Kreq = 2000 * v('Tf_Nm') * v('SH') / (v('muT') * v('nb') * v('Dt_mm'));
end

% ---------------------------------------------------------------- checks
preloadIds = {'thread', 'strength_class', 'friction_class', 'nu'};
if custom
    preloadIds{end + 1} = 'muG';
end
checks = gbd.calc.check();
checks(end + 1) = gbd.calc.shared.limitCheck('bolt_load', say('bolt_check_bolt_load'), F_SA, F_SAlim, 'N', ...
    'max', inputReason(bad, {'thread', 'strength_class', 'Phi', 'FA_N'}, label));
if flange
    checks(end + 1) = gbd.calc.shared.limitCheck('slip', say('bolt_check_slip'), F_KR, F_Kreq, 'N', ...
        'min', inputReason(bad, [preloadIds, {'alphaA', 'Phi', 'FA_N', 'Tf_Nm', 'nb', 'Dt_mm', 'muT', 'SH'}], label));
else
    why = inputReason(bad, [preloadIds, {'alphaA', 'Phi', 'FA_N', 'bolt_mode'}], label);
    if ~isempty(why)
        checks(end + 1) = gbd.calc.check('separation', say('bolt_check_separation'), 'not_evaluated', ...
            NaN, 0, 'N', why);
    else
        state = 'finding';
        if F_KR > 0
            state = 'pass';
        end
        checks(end + 1) = gbd.calc.check('separation', say('bolt_check_separation'), state, F_KR, 0, 'N', ...
            say('bolt_reason_separation', short(F_KR, 0)));
    end
end

% ---------------------------------------------------------------- warnings on the result
c = checks(strcmp({checks.id}, 'bolt_load'));
if strcmp(c.state, 'finding')
    warnings(end + 1) = gbd.calc.warn('bolt_overload', 'thread', 'warning', ...
        say('bolt_overload_msg', short(F_SA, F_SAlim), short(F_SAlim)), ...
        say('bolt_overload_action', label.FA_N, gbd.calc.shared.roundBound(F_SAlim / Phi, 'down')));
end
% (15.58) is stated for the assembly at 90 % of the yield point
if ok('nu') && abs(v('nu') - 0.9) > 1e-9
    warnings(end + 1) = gbd.calc.warn('bolt_nu_rule', 'nu', 'info', say('bolt_nu_rule_msg', v('nu')), ...
        say('bolt_nu_rule_action', label.nu));
end
if ok('nu') && v('nu') - 0.8 > 1e-9
    warnings(end + 1) = gbd.calc.warn('bolt_high_preload', 'nu', 'info', ...
        say('bolt_high_preload_msg', v('nu')), say('bolt_high_preload_action', label.nu));
end
c = checks(strcmp({checks.id}, 'separation'));
if ~isempty(c) && strcmp(c.state, 'finding')
    warnings(end + 1) = gbd.calc.warn('bolt_separation', 'FA_N', 'warning', ...
        say('bolt_separation_msg', short(F_KR, 0)), ...
        say('bolt_separation_action', label.FA_N, gbd.calc.shared.roundBound(F_Mmin / (1 - Phi), 'down')));
end
c = checks(strcmp({checks.id}, 'slip'));
if ~isempty(c) && strcmp(c.state, 'finding')
    % n D_t F_KR has to reach K = 2000 T S_H/mu_T; at most pi D_t/e_min heads fit on the
    % bolt circle (the heads e_min apart, their width across corners, ISO 4017, so that
    % they do not touch however they turn; no wrench clearance is added)
    field = 'nb';
    if F_KR > 0
        K = 2000 * v('Tf_Nm') * v('SH') / (v('muT') * F_KR);
        need = ceil(K / v('Dt_mm'));
        fit = min(floor(pi * v('Dt_mm') / e), def.nb.hi);
        if need <= fit
            action = say('bolt_slip_action', label.nb, need, fit);
        else
            % the least whole-millimetre circle on which enough heads fit
            Dt = ceil(sqrt(K * e / pi));
            while min(floor(pi * Dt / e), def.nb.hi) * Dt < K && Dt < def.Dt_mm.hi
                Dt = Dt + 1;
            end
            field = 'thread';
            action = say('bolt_slip_action_circle', need, fit, label.Dt_mm, ceil(K / Dt), Dt);
        end
    else
        action = say('bolt_slip_action_none', label.FA_N);
    end
    warnings(end + 1) = gbd.calc.warn('bolt_slip', field, 'warning', ...
        say('bolt_slip_msg', short(F_KR, F_Kreq), short(F_Kreq)), action);
end
if ok('friction_class') && ~custom
    for id = {'muG', 'muK'}
        x = [];
        if isfield(in, id{1})
            x = in.(id{1});
        end
        if isnumeric(x) && isscalar(x) && isreal(x) && isfinite(x) && x ~= def.(id{1}).default
            warnings(end + 1) = gbd.calc.warn('bolt_custom_friction', id{1}, 'info', ...
                say('bolt_custom_friction_msg', label.(id{1}), x, muClass), ...
                say('bolt_custom_friction_action')); %#ok<AGROW>
        end
    end
end

% ---------------------------------------------------------------- rows
B = 'Springer Handbook of Mechanical Engineering (2021), 15.2.3';
ISO = 'BS ISO 724:2023, 5; BS ISO 68-1:2023, 5';
rows = gbd.calc.row();
rows = addRow(rows, 'd', 'd', d, 'mm', say('bolt_m_d'), 'ISO 261');
rows = addRow(rows, 'P', 'P', P, 'mm', say('bolt_m_P'), 'ISO 261');
rows = addRow(rows, 'd2', 'd_2', t.d2, 'mm', say('bolt_m_d2'), ISO);
rows = addRow(rows, 'd3', 'd_3', t.d3, 'mm', say('bolt_m_d3'), ISO);
rows = addRow(rows, 'd0', 'd_0', t.d0, 'mm', say('bolt_m_d0'), 'ISO 898-1');
rows = addRow(rows, 'As', 'A_s', t.As, 'mm²', say('bolt_m_As'), 'ISO 898-1');
rows = addRow(rows, 'DKm', 'D_{Km}', DKm, 'mm', say('bolt_m_DKm'), [B ', 534, (15.53); ISO 4017; ISO 273']);
friction = 'Würth, DINO, Tab. 3 (VDI 2230-1)';
if custom
    friction = 'VDI 2230-1';
end
rows = addRow(rows, 'mu', '\mu_G', muG, '–', say('bolt_m_mu'), friction);
rows = addRow(rows, 'muK', '\mu_K', muK, '–', say('bolt_m_muK'), friction);
rows = addRow(rows, 'Rp02', 'R_{p0.2}', Rp02, 'MPa', say('bolt_m_Rp02'), 'ISO 898-1');
rows = addRow(rows, 'F_M', 'F_M', r.F_M, 'N', say('bolt_m_F_M'), ['VDI 2230-1; ' B ', 535, (15.56), (15.57)']);
rows = addRow(rows, 'M_A', 'M_A', r.M_A, 'N·m', say('bolt_m_M_A'), [B ', 523, (15.19); 533–535, (15.49)–(15.54)']);
rows = addRow(rows, 'M_A_apx', 'M_{A,apx}', r.M_A_apx, 'N·m', ...
    say('bolt_m_M_A_apx', twoDigits(100 * abs(r.M_A_apx / r.M_A - 1))), [B ', 535, (15.55)']);
rows = addRow(rows, 'K_eq', 'K', 1000 * r.M_A / (r.F_M * d), '–', say('bolt_m_K_eq'), 'NASA RP-1228, 17 (T = KFd)');
rows = addRow(rows, 'F_Mmin', 'F_{M,min}', F_Mmin, 'N', say('bolt_m_F_Mmin'), [B ', 531, (15.42)']);
rows = addRow(rows, 'F_S', 'F_S', F_S, 'N', say('bolt_m_F_S'), [B ', 532, (15.43), (15.47)']);
rows = addRow(rows, 'F_02', 'F_{0.2}', F_02, 'N', say('bolt_m_F_02'), 'ISO 898-1, As Rp0,2');
rows = addRow(rows, 'util', 'F_S/F_{0.2}', F_S / F_02, '–', say('bolt_m_util'), 'ISO 898-1');
rows = addRow(rows, 'F_SA', 'F_{SA}', F_SA, 'N', say('bolt_m_F_SA'), [B ', 532, (15.43), (15.48)']);
rows = addRow(rows, 'F_SAlim', 'F_{SA,zul}', F_SAlim, 'N', say('bolt_m_F_SAlim'), [B ', 535, (15.57), (15.58)']);
rows = addRow(rows, 'F_KR', 'F_{KR}', F_KR, 'N', say('bolt_m_F_KR'), [B ', 532, (15.46)']);
if flange
    rows = addRow(rows, 'F_Kreq', 'F_{K,req}', F_Kreq, 'N', say('bolt_m_F_Kreq'), [B ', 527–528, (15.20)']);
end

% ---------------------------------------------------------------- headline, summary, drawing
out.headline = gbd.calc.shared.headline(say('bolt_headline'), r.M_A, 'N·m', checks);
if isnan(out.headline.value) && strcmp(out.headline.state, 'pass')
    out.headline.state = 'not_evaluated';      % no torque (D_Km or mu_K at fault)
end
if isfinite(r.M_A)
    s = say('bolt_summary', choiceText('thread', in.thread), choiceText('strength_class', in.strength_class), ...
        short(r.M_A), short(r.F_M), jointText(checks));
else
    why = inputReason(bad, [preloadIds, {'DKm_mm', 'muK'}], label);
    s = say('bolt_summary_none', why);
end
out.summary_tr = s{1};
out.summary_en = s{2};
out.rows = rows;
out.checks = checks;
out.warnings = warnings;
out.figures = {};
out.zero_load = isequal(FA, 0) && (~flange || isequal(v('Tf_Nm'), 0));
if isfinite(r.F_M)
    forces = [F_Mmin, r.F_M, F_S, F_02];
    if flange
        forces(end + 1) = F_Kreq;
    end
    out.figures = {@(ax, lang) drawForces(ax, lang, forces)};
end
end

% ---------------------------------------------------------------- helpers

function x = valueOf(in, id, bad)
% The value of a number input, NaN when it is at fault or empty.
x = NaN;
if ~any(strcmp(bad, id)) && isfield(in, id) && ~isempty(in.(id))
    x = in.(id);
end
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
why = say('bolt_reason_inputs', {tr, en});
end

function rows = addRow(rows, id, symbol, value, unit, method, source)
% A result row, kept only when its value is a number.
if ~(isscalar(value) && isfinite(value))
    return
end
rows(end + 1) = gbd.calc.row(id, say(['bolt_row_' id]), symbol, value, unit, method, source);
end

function t = choiceText(id, value)
% The label of a choice value in both languages, {tr, en}.
key = ['choice_' id '_' char(value)];
t = {gbd.ui.str(key, 'tr'), gbd.ui.str(key, 'en')};
end

function t = twoDigits(x)
% A number with two significant digits, in both languages ({tr, en}).
t = {gbd.ui.fmt(x, 'tr', 'Significant', 2), gbd.ui.fmt(x, 'en', 'Significant', 2)};
end

function t = jointText(checks)
% Whether the joint carries its load, {tr, en}: the check that fails with its value and its
% limit, the overloaded bolt first; or why it is not known; or that it holds.
for c = checks
    if strcmp(c.state, 'finding')
        key = strrep(['bolt_summary_' c.id], '_bolt_load', '_load');
        args = {short(c.value, c.limit), short(c.limit)};
        t = say(key, args{1:1 + ~strcmp(c.id, 'separation')});
        return
    end
end
open = checks(strcmp({checks.state}, 'not_evaluated'));
if ~isempty(open)
    t = say('bolt_summary_open', {open(1).reason_tr, open(1).reason_en});
else
    t = say(['bolt_summary_good_' checks(2).id]);
end
end

function t = short(varargin)
% A calculated value for a sentence (gbd.calc.shared.short).
t = gbd.calc.shared.short(varargin{:});
end

function t = say(key, varargin)
% A dictionary text in both languages ({tr, en}), filled (gbd.calc.shared.say).
t = gbd.calc.shared.say(key, varargin{:});
end
