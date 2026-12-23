function out = compute(in)
%COMPUTE The shaft calculator: the fatigue and static safeties of one section, the first
%   bending critical speed, the deflection and the slopes.
%   out = gbd.calc.shaft.compute(in) follows the calculator contract
%   (gbd.calc.validateOut) for the inputs in of gbd.calc.shaft.spec.
%
%   Strength by the design's method: legacy shaft_check (Shigley 10th ed., Marin factors
%   and the Goodman line; von Mises at limit load) with the page's material, notch and
%   Marin factors and criteria; k_a empty is the ground surface 1.38 S_u^-0.067 (Shigley
%   11th ed., Table 6-2); k_b by its relation from 2.79 to 254 mm, below it its value at
%   2.79 mm, above it 0.6, the lower end of the 0.60 to 0.75 Shigley gives for larger sizes
%   (Shigley 10th ed., after (6-20)), with an info note on d_o outside the range that says
%   which (the design's own shafts, 20 to 200 mm, stay inside). The critical speed from gbd.calc.shaft.critical, the deflection
%   and slopes from gbd.calc.shaft.deflection (the transverse load F_r at the disc).
%   Checks: n_f (n_f >= n_f,min), n_y (>= 1), n_u (>= 1), critical (n_crit >= k_crit
%   k_cont n), deflection (between supports the deflection under the load at most y_lim,
%   Dudley's limit at the mesh; at an overhung tip only when the tip limit y_tip,lim is
%   given) and, when theta_lim is given, slope (the larger slope at the bearings at most
%   theta_lim). Only the inputs of the chosen model are checked: x
%   between supports, a overhung. A check whose inputs are missing or invalid is not
%   evaluated and names them; an overhung disc without mass leaves the critical speed not
%   evaluated (its model has no other mass). Every finding has a warning on the field to
%   change that says which way and how far: the outer diameter that meets n_f, n_y, n_u or
%   the critical speed with the same bore and loads, or that brings the deflection or the
%   slope (both with 1/I) to its limit, as a round number (gbd.calc.shared.roundBound). The
%   headline is the strength margin, the least of n_f/n_f,min, n_y and n_u. The summary says
%   whether the shaft carries its loads, which safety factor comes closest to its limit and,
%   when only another check fails, which one. Every text comes from data/strings/shaft.csv.

S = gbd.calc.shaft.spec();
label = struct();
def = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
    def.(d.id) = d;
end

% ---------------------------------------------------------------- inputs of the model
[warnings, bad] = gbd.calc.shared.checkInputs(in, S, {'shaft_model', 'shaft_method'});
model = '';
if ~any(strcmp(bad, 'shaft_model'))
    model = char(in.shaft_model);
end
own = {'ylim_mm'};
ylimId = 'ylim_mm';                          % the deflection limit of the model
if strcmp(model, 'simply_supported')
    own = {'x_mm', 'ylim_mm'};
    ylimId = 'ylim_mm';
elseif strcmp(model, 'overhung')
    own = {'a_mm', 'ytiplim_mm'};
    ylimId = 'ytiplim_mm';
end
COMMON = {'do_mm', 'di_mm', 'L_mm', 'md_kg', 'Fr_N', 'T_Nm', 'Malt_Nm', 'Fa_N', 'Tlim_Nm', ...
    'Mlim_Nm', 'Falim_N', 'n_rpm', 'Su_MPa', 'Sy_MPa', 'E_MPa', 'rho_kgm3', 'Kf', 'Kfs', 'ka', 'ke', ...
    'nfmin', 'kult', 'ncrmargin', 'ncontmax', 'thetalim_rad'};
[w, more] = gbd.calc.shared.checkInputs(in, S, [COMMON, own]);
warnings = [warnings, w];
bad = [bad, more];

% the bore narrower than the shaft
if ~any(ismember({'do_mm', 'di_mm'}, bad)) && in.di_mm >= in.do_mm
    warnings(end + 1) = gbd.calc.warn('shaft_bore', 'di_mm', 'error', ...
        say('shaft_bore_msg', in.di_mm, in.do_mm), say('shaft_bore_action', label.di_mm, in.do_mm));
    bad{end + 1} = 'di_mm';
end
% the disc within the span
if strcmp(model, 'simply_supported') && ~any(ismember({'x_mm', 'L_mm'}, bad)) && ~isempty(in.x_mm) ...
        && ~(in.x_mm > 0 && in.x_mm < in.L_mm)
    warnings(end + 1) = gbd.calc.warn('shaft_position', 'x_mm', 'error', ...
        say('shaft_position_msg', in.x_mm, in.L_mm), say('shaft_position_action', label.x_mm, in.L_mm));
    bad{end + 1} = 'x_mm';
end

v = @(id) valueOf(in, id, bad);
d_o = v('do_mm');
d_i = v('di_mm');
L = v('L_mm');
x = NaN;
if strcmp(model, 'simply_supported') && ~any(strcmp(bad, 'x_mm'))
    x = v('x_mm');
    if isnan(x)                              % empty: mid-span
        x = L / 2;
    end
end
a = NaN;
if strcmp(model, 'overhung')
    a = v('a_mm');
end
m_d = v('md_kg');

% ---------------------------------------------------------------- strength (the design's method)
lin = struct('shaft_su', v('Su_MPa'), 'shaft_sy', v('Sy_MPa'), 'Kf', v('Kf'), 'Kfs', v('Kfs'), ...
    'ka', v('ka'), 'ke', v('ke'), 'nf_min', v('nfmin'), 'ult_factor', v('kult'));
if isnan(lin.ka) && ~any(strcmp(bad, 'ka'))
    lin.ka = 1.38 * lin.shaft_su^(-0.067);   % ground surface, Shigley 11th ed., Table 6-2
end
sload = [v('T_Nm'), v('Malt_Nm'), v('Fa_N'), v('Tlim_Nm'), v('Mlim_Nm'), v('Falim_N')];
ds = d_o;
if any(strcmp(bad, 'shaft_method'))          % no strength without a valid method
    ds = NaN;
end
sh = heldCheck(ds, d_i, sload, lin);
k_b = sizeFactor(ds);
if ds < 2.79 || ds > 254
    % Shigley's k_b relation (6-20) holds from 2.79 to 254 mm: below, held at its value at
    % 2.79 mm; above, 0.6, the lower end of the 0.60 to 0.75 Shigley gives for larger sizes
    % (sizeFactor). The note says which
    key = 'shaft_kb_range_low_msg';
    if ds > 254
        key = 'shaft_kb_range_high_msg';
    end
    warnings(end + 1) = gbd.calc.warn('shaft_kb_range', 'do_mm', 'info', ...
        say(key, ds, k_b), say('shaft_kb_range_action', label.do_mm));
end

% ---------------------------------------------------------------- critical speed, deflection
n_crit = NaN;
n_disc = NaN;
n_shaft = NaN;
D = [];
if ~isempty(model)
    mat = struct('E', v('E_MPa'), 'rho', v('rho_kgm3') * 1e-9);
    [n_crit, n_disc, n_shaft] = gbd.calc.shaft.critical(model, d_o, d_i, L, m_d, a, x, mat);
    D = gbd.calc.shaft.deflection(model, d_o, d_i, L, v('Fr_N'), x, a, v('E_MPa'));
end
n_lim = v('ncrmargin') * v('ncontmax') * v('n_rpm');
y = NaN;
theta = NaN;
if ~isempty(D)
    y = D.y_load;                            % under the load; overhung: the tip
    theta = max(D.theta_A, D.theta_B);
end

% ---------------------------------------------------------------- checks
geo = [{'shaft_model', 'do_mm', 'di_mm', 'L_mm'}, own];
need = struct( ...
    'n_f', {{'shaft_method', 'do_mm', 'di_mm', 'T_Nm', 'Malt_Nm', 'Fa_N', 'Su_MPa', 'Kf', 'Kfs', 'ka', 'ke', 'nfmin'}}, ...
    'n_y', {{'shaft_method', 'do_mm', 'di_mm', 'Tlim_Nm', 'Mlim_Nm', 'Falim_N', 'Sy_MPa'}}, ...
    'n_u', {{'shaft_method', 'do_mm', 'di_mm', 'Tlim_Nm', 'Mlim_Nm', 'Falim_N', 'Su_MPa', 'kult'}}, ...
    'critical', {[geo, {'md_kg', 'E_MPa', 'rho_kgm3', 'n_rpm', 'ncrmargin', 'ncontmax'}]}, ...
    'deflection', {[geo, {'Fr_N', 'E_MPa'}, {ylimId}]}, ...
    'slope', {[geo, {'Fr_N', 'E_MPa', 'thetalim_rad'}]});
whyMass = {};
if strcmp(model, 'overhung') && m_d == 0
    whyMass = say('shaft_reason_overhung_mass', label.md_kg);
    warnings(end + 1) = gbd.calc.warn('shaft_overhung_mass', 'md_kg', 'info', ...
        say('shaft_overhung_mass_msg'), say('shaft_overhung_mass_action', label.md_kg));
end
% no stress (the loads of fatigue, or the limit loads, all zero): that safety has no
% bound, ∞ and not evaluated; one flag, out.zero_load, for the checks and the page
zeroLoad = (sh.sigma_a == 0 && sh.sigma_m == 0) || sh.sigma_lim == 0;
checks = gbd.calc.check();
checks(end + 1) = checkOf('n_f', sh.n_f, lin.nf_min, '–', 'min', {}, zeroLoad);
checks(end + 1) = checkOf('n_y', sh.n_yield, 1, '–', 'min', {}, zeroLoad);
checks(end + 1) = checkOf('n_u', sh.n_ult, 1, '–', 'min', {}, zeroLoad);
checks(end + 1) = checkOf('critical', n_crit, n_lim, 'rpm', 'min', whyMass);
% the deflection: under the gear between two supports (Dudley's limit at the mesh); at
% an overhung tip only against a tip limit the user gives
if ~strcmp(model, 'overhung') || any(strcmp(bad, ylimId)) ...
        || (isfield(in, ylimId) && ~isempty(in.(ylimId)))
    checks(end + 1) = checkOf('deflection', y, v(ylimId), 'mm', 'max', {});
end
if any(strcmp(bad, 'thetalim_rad')) || (isfield(in, 'thetalim_rad') && ~isempty(in.thetalim_rad))
    checks(end + 1) = checkOf('slope', theta, v('thetalim_rad'), 'rad', 'max', {});
end

% ---------------------------------------------------------------- warnings on the result
% each strength finding: the outer diameter, with the same bore and loads, that meets it;
% or the load that strains the section most at limit load: in the von Mises stress a torque
% counts sqrt(3)/2 times a bending moment (W_t = 2 W_b)
limitLoad = label.Mlim_Nm;
if sqrt(3) / 2 * v('Tlim_Nm') > v('Mlim_Nm')
    limitLoad = label.Tlim_Nm;
end
strengthWarn = { ...
    'n_f', 'shaft_fatigue', @(c) c.n_f >= lin.nf_min, sh.n_f, lin.nf_min, label.Malt_Nm
    'n_y', 'shaft_yield', @(c) c.n_yield >= 1, sh.n_yield, 1, limitLoad
    'n_u', 'shaft_ultimate', @(c) c.n_ult >= 1, sh.n_ult, 1, limitLoad};
for k = 1:size(strengthWarn, 1)
    [id, code, meets, value, least, loadLabel] = strengthWarn{k, :};
    if ~strcmp(stateOf(checks, id), 'finding')
        continue
    end
    dreq = strengthDiameter(d_o, d_i, sload, lin, def.do_mm.hi, meets);
    if isnan(dreq)
        action = say('shaft_fatigue_action_none', label.do_mm, def.do_mm.hi, loadLabel);
    else
        action = say('shaft_fatigue_action', label.do_mm, dreq, loadLabel);
    end
    told = {gbd.calc.shared.short(value, least), least};
    if strcmp(id, 'n_u')
        told = [{in.kult}, told];           %#ok<AGROW> the load it breaks at
    end
    warnings(end + 1) = gbd.calc.warn(code, 'do_mm', 'warning', say([code '_msg'], told{:}), action); %#ok<AGROW>
end
% the length that lets the shaft flex: the span between the bearings, or the overhang
other = 'L_mm';
if strcmp(model, 'overhung')
    other = 'a_mm';
end
if strcmp(stateOf(checks, 'critical'), 'finding')
    fast = @(c) gbd.calc.shaft.critical(model, c, d_i, L, m_d, a, x, mat) >= n_lim;
    dreq = leastDiameter(d_o, def.do_mm.hi, fast);
    if isnan(dreq)
        action = say('shaft_critical_action_none', label.do_mm, def.do_mm.hi, label.(other));
    else
        action = say('shaft_critical_action', label.do_mm, dreq, label.(other));
    end
    warnings(end + 1) = gbd.calc.warn('shaft_critical', 'do_mm', 'warning', ...
        say('shaft_critical_msg', gbd.calc.shared.short(n_crit, n_lim), n_lim), action);
end
% the deflection and the slope go with 1/I: the outer diameter that gives the limit with
% the same bore; or a shorter shaft
bendMsg = 'shaft_deflection_msg';
if strcmp(model, 'overhung')
    bendMsg = 'shaft_tip_msg';                      % no teeth at the end of an overhang
end
bend = {'deflection', 'shaft_deflection', y, v(ylimId), bendMsg
    'slope', 'shaft_slope', theta, v('thetalim_rad'), 'shaft_slope_msg'};
for k = 1:size(bend, 1)
    [id, code, value, lim, msg] = bend{k, :};
    if ~strcmp(stateOf(checks, id), 'finding')
        continue
    end
    need_d = (d_i^4 + (d_o^4 - d_i^4) * value / lim)^(1 / 4);
    if need_d <= def.do_mm.hi
        action = say('shaft_deflection_action', label.do_mm, ...
            min(gbd.calc.shared.roundBound(need_d, 'up'), def.do_mm.hi), label.(other));
    else
        action = say('shaft_deflection_action_none', label.do_mm, def.do_mm.hi, label.(other));
    end
    warnings(end + 1) = gbd.calc.warn(code, 'do_mm', 'warning', ...
        say(msg, gbd.calc.shared.short(value, lim), lim), action); %#ok<AGROW>
end

% ---------------------------------------------------------------- rows
% the sources are citations only, the same on both pages
SHIG = 'Shigley''s Mechanical Engineering Design, 10th ed.';
SH = [SHIG ' (Marin, Goodman)'];
MISES = 'von Mises';
CR = 'Springer Handbook of Mechanical Engineering (2021), 15.3.5';
BEAM = [SHIG ', Table A-9'];
rows = gbd.calc.row();
rows = addRow(rows, 'sigma_a', '\sigma_a', sh.sigma_a, 'MPa', say('shaft_m_sigma_a'), SH);
rows = addRow(rows, 'sigma_m', '\sigma_m', sh.sigma_m, 'MPa', say('shaft_m_sigma_m'), SH);
rows = addRow(rows, 'k_b', 'k_b', k_b, '–', say('shaft_m_k_b'), [SHIG ' (Marin)']);
rows = addRow(rows, 'S_e', 'S_e', sh.S_e, 'MPa', say('shaft_m_S_e', lin.ka), SH);
rows = addRow(rows, 'n_f', 'n_f', sh.n_f, '–', say('shaft_m_n_f'), SH);
rows = addRow(rows, 'sigma_lim', '\sigma_{lim}', sh.sigma_lim, 'MPa', say('shaft_m_sigma_lim'), MISES);
rows = addRow(rows, 'n_y', 'n_y', sh.n_yield, '–', say('shaft_m_n_y'), MISES);
rows = addRow(rows, 'n_u', 'n_u', sh.n_ult, '–', say('shaft_m_n_u'), [MISES '; 14 CFR 23.303']);
rows = addRow(rows, 'n_crit', 'n_{crit}', n_crit, 'rpm', say(['shaft_m_n_crit_' modelKey(model)]), CR);
rows = addRow(rows, 'n_lim', 'n_{lim}', n_lim, 'rpm', say('shaft_m_n_lim'), CR);
rows = addRow(rows, 'n_disc', 'n_{disc}', n_disc, 'rpm', say(['shaft_m_n_disc_' modelKey(model)]), CR);
rows = addRow(rows, 'n_shaft', 'n_{shaft}', n_shaft, 'rpm', say('shaft_m_n_shaft'), CR);
if ~isempty(D)
    rows = addRow(rows, 'y_load', 'y_{load}', D.y_load, 'mm', say(['shaft_m_y_load_' modelKey(model)]), BEAM);
    rows = addRow(rows, 'y_max', 'y_{max}', D.y_max, 'mm', say(['shaft_m_y_max_' modelKey(model)]), BEAM);
    rows = addRow(rows, 'x_max', 'x_{max}', D.x_max, 'mm', say('shaft_m_x_max'), BEAM);
    rows = addRow(rows, 'theta_A', '\theta_A', D.theta_A, 'rad', say(['shaft_m_theta_A_' modelKey(model)]), BEAM);
    rows = addRow(rows, 'theta_B', '\theta_B', D.theta_B, 'rad', say(['shaft_m_theta_B_' modelKey(model)]), BEAM);
    rows = addRow(rows, 'y_tip', 'y_{tip}', D.y_tip, 'mm', say('shaft_m_y_tip'), BEAM);
    rows = addRow(rows, 'M_max', 'M_{max}', D.M_max, 'N·m', say(['shaft_m_M_max_' modelKey(model)]), BEAM);
end

% ---------------------------------------------------------------- headline, summary, drawing
strength = checks(ismember({checks.id}, {'n_f', 'n_y', 'n_u'}));
value = NaN;
if all(strcmp({strength.state}, 'pass') | strcmp({strength.state}, 'finding'))
    value = min([sh.n_f / lin.nf_min, sh.n_yield, sh.n_ult]);
end
out.headline = gbd.calc.shared.headline(say('shaft_headline'), value, '–', checks, {'min', 1});
if ~isnan(value)
    t = summaryOf(strength, checks);
else
    first = strength(find(strcmp({strength.state}, 'not_evaluated'), 1));
    t = say('shaft_summary_none', {first.reason_tr, first.reason_en});
end
out.summary_tr = t{1};
out.summary_en = t{2};
out.rows = rows;
out.checks = checks;
out.warnings = warnings;
out.figures = {};
out.zero_load = zeroLoad;
if ~isempty(D) && all(isfinite([D.ys, D.Ms]))
    out.figures = {@(ax, lang) drawShaft(ax, lang, D)};
end

    function c = checkOf(id, value, limit, unit, sense, why, zeroLoad)
        % The check id: not evaluated when an input it needs is at fault (or for the
        % reason why), each with its reason; zeroLoad true for a safety without stress.
        if nargin < 7
            zeroLoad = false;
        end
        r = inputReason(bad, need.(id), label);
        if isempty(r)
            r = why;
        end
        if ~isempty(r)
            value = NaN;
        end
        c = gbd.calc.shared.limitCheck(id, say(['shaft_check_' id]), value, limit, unit, sense, r, zeroLoad);
    end
end

% ---------------------------------------------------------------- helpers

function s = stateOf(checks, id)
% The state of the check id; '' when it is not listed.
s = '';
c = checks(strcmp({checks.id}, id));
if ~isempty(c)
    s = c.state;
end
end

function t = summaryOf(strength, checks)
% The summary {tr, en} of a section whose three safety factors are known: whether the shaft
% carries its loads, the factor nearest to its limit, the other two; when the strength is
% sufficient, the other check that fails, or that one could not be evaluated.
short = @(c) gbd.calc.shared.short(c.value, c.limit);
[~, k] = min([strength.value] ./ [strength.limit]);
c = strength(k);
near = @(key) say(key, say(['shaft_near_' c.id]), short(c), c.limit);
others = strength([1:k - 1, k + 1:end]);
rest = say(['shaft_rest_' c.id], short(others(1)), short(others(2)));
bad = checks(strcmp({checks.state}, 'finding'));
if strcmp(c.state, 'finding')
    t = say('shaft_summary_bad', near('shaft_summary_below'), rest);
elseif ~isempty(bad)
    t = say('shaft_summary_other', say(['shaft_other_' bad(1).id], short(bad(1)), bad(1).limit), ...
        near('shaft_summary_near_strength'));
elseif any(strcmp({checks.state}, 'not_evaluated'))
    t = say('shaft_summary_open', near('shaft_summary_near_strength'));
else
    t = say('shaft_summary_good', near('shaft_summary_near'), rest);
end
end

function k_b = sizeFactor(d_o, raw)
% The size factor of legacy shaft_check (Shigley 10th ed., (6-20), Marin size factor in
% bending and torsion, d in mm): 1.24 d^-0.107 up to 51 mm, 1.51 d^-0.157 above. The
% relation holds from 2.79 to 254 mm: below, its value at 2.79 mm; above, 0.6, the lower
% end of the 0.60 to 0.75 Shigley gives for larger sizes in bending and torsion (Shigley
% 10th ed., after (6-20)), not the relation's own end value, 1.51 254^-0.157 = 0.633: the
% lower end is the safe side and has a source. sizeFactor(d_o, true) is the relation as
% legacy shaft_check applies it at every diameter.
if nargin < 2
    raw = false;
end
if ~raw && d_o < 2.79
    d_o = 2.79;
end
if d_o <= 51
    k_b = 1.24 * d_o^(-0.107);
elseif raw || ~(d_o > 254)
    k_b = 1.51 * d_o^(-0.157);
else
    k_b = 0.6;
end
end

function sh = heldCheck(d_o, d_i, load, lin)
% legacy shaft_check at the outer diameter d_o with k_b held to its range (sizeFactor):
% outside 2.79 to 254 mm S_e and n_f are scaled to the held k_b; inside, shaft_check's
% own result, unchanged.
sh = shaft_check(d_o, d_i, load(1), load(2), load(3), load(4), load(5), load(6), lin);
k = sizeFactor(d_o);
k0 = sizeFactor(d_o, true);
if k ~= k0 && isfinite(k0)
    sh.S_e = sh.S_e * k / k0;
    sh.n_f = 1 / (sh.sigma_a / sh.S_e + sh.sigma_m / lin.shaft_su);
    sh.ok = sh.n_f >= lin.nf_min && sh.n_yield >= 1 && sh.n_ult >= 1;
end
end

function d = strengthDiameter(d_o, d_i, load, lin, dmax, meets)
% The least whole-millimetre outer diameter above d_o, at most dmax, whose safeties
% (legacy shaft_check with the same bore and loads) meet the rule meets(sh); NaN when
% none up to dmax does.
d = leastDiameter(d_o, dmax, @(c) meets(heldCheck(c, d_i, load, lin)));
end

function d = leastDiameter(d_o, dmax, meets)
% The least whole-millimetre diameter above d_o, at most dmax, that meets the rule
% meets(d); NaN when none does.
d = NaN;
for c = floor(d_o) + 1:dmax
    if meets(c)
        d = c;
        return
    end
end
end

function k = modelKey(model)
% The key part of a text that differs by model.
k = 'ss';
if strcmp(model, 'overhung')
    k = 'oh';
end
end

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
why = say('shaft_reason_inputs', {tr, en});
end

function rows = addRow(rows, id, symbol, value, unit, method, source)
% A result row, kept only when its value is a number (∞ too: a safety without load).
if ~(isscalar(value) && ~isnan(value))
    return
end
rows(end + 1) = gbd.calc.row(id, say(['shaft_row_' id]), symbol, value, unit, method, source);
end

function t = say(key, varargin)
% A dictionary text in both languages ({tr, en}), filled (gbd.calc.shared.say).
t = gbd.calc.shared.say(key, varargin{:});
end
