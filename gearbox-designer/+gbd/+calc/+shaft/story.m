function Y = story(in, out)
%STORY What the shaft calculation does, step by step, for its report.
%   Y = gbd.calc.shaft.story(in, out) for the inputs in and their result out
%   (gbd.calc.shaft.compute), with the fields of gbd.calc.bolt.story: lead, purpose, steps,
%   meaning, limits, unused. The section modulus W_b, the area A, the second moment I, the
%   mass per length and the stiffness at the disc are values on the way, without a row.
%   gbd.report.calcDocument writes the report from it. The texts:
%   data/strings/storyshaft.csv.

overhung = strcmp(char(in.shaft_model), 'overhung');
none = {'', ''};
SHAPE = say('storyshaft_shape_source');
BEAM = say('storyshaft_beam_source');
s = gbd.calc.step();
way = @(title, text, tpl, symbol, unit, label, source) gbd.calc.step(title, text, tpl, '', source, ...
    'Symbol', symbol, 'Unit', unit, 'Label', say(['storyshaft_' label]));

% ---- the section
s(end + 1) = way(say('storyshaft_1_title'), say('storyshaft_1_text'), 'π («d_o»^4 - «d_i»^4)/(32 «d_o»)', ...
    'W_b', 'mm³', 'Wb', SHAPE);
s(end + 1) = way(none, none, 'π («d_o»^2 - «d_i»^2)/4', 'A', 'mm²', 'A', SHAPE);

% ---- fatigue
s(end + 1) = gbd.calc.step(say('storyshaft_2_title'), say('storyshaft_2_text'), ...
    '1000 «K_f» «M_{alt}»/«W_b»', 'sigma_a');
s(end + 1) = gbd.calc.step(none, say('storyshaft_2_mean'), ...
    'sqrt((«F_a»/«A»)^2 + 3 (1000 «K_{fs}» «T»/(2 «W_b»))^2)', 'sigma_m');
s(end + 1) = gbd.calc.step(say('storyshaft_3_title'), say('storyshaft_3_text'), sizeFormula(in.do_mm), 'k_b');
if isempty(in.ka)
    s(end + 1) = way(none, say('storyshaft_3_ka'), '1.38 «S_u»^-0.067', 'k_a', '–', 'ka', say('storyshaft_ka_source'));
end
s(end + 1) = gbd.calc.step(none, say('storyshaft_3_limit'), 'min(0.5 «S_u», 700) «k_a» «k_b» «k_e»', 'S_e');
s(end + 1) = gbd.calc.step(say('storyshaft_4_title'), say('storyshaft_4_text'), ...
    '1/(«\sigma_a»/«S_e» + «\sigma_m»/«S_u»)', 'n_f');

% ---- the limit load
s(end + 1) = gbd.calc.step(say('storyshaft_5_title'), say('storyshaft_5_text'), ...
    'sqrt((1000 «M_{lim}»/«W_b» + «F_{a,lim}»/«A»)^2 + 3 (1000 «T_{lim}»/(2 «W_b»))^2)', 'sigma_lim');
s(end + 1) = gbd.calc.step(none, say('storyshaft_5_yield'), '«S_y»/«\sigma_{lim}»', 'n_y');
s(end + 1) = gbd.calc.step(none, say('storyshaft_5_break'), '«S_u»/(«k_{ult}» «\sigma_{lim}»)', 'n_u');
s(end + 1) = gbd.calc.step(say('storyshaft_8_title'), say('storyshaft_8_text'), ...
    'min(«n_f»/«n_{f,min}», «n_y», «n_u»)');

% ---- the critical speed
model = 'between';
place = cell(0, 5);
if overhung
    model = 'overhung';
elseif isempty(in.x_mm) && ~isempty(in.L_mm)
    label = say('storyshaft_middle');
    place = {'x', in.L_mm / 2, 'mm', label{:}};
end
s(end + 1) = way(say('storyshaft_6_title'), say('storyshaft_6_text'), 'π («d_o»^4 - «d_i»^4)/64', 'I', 'mm⁴', 'I', SHAPE);
if overhung
    k = '3 «E» «I»/(«a»^2 («L» + «a»))';
else
    k = '3 «E» «I» «L»/(«x»^2 («L» - «x»)^2)';
end
s(end + 1) = gbd.calc.step(none, say(['storyshaft_6_' model]), k, '', BEAM, 'Symbol', 'k', 'Unit', 'N/mm', ...
    'Label', say('storyshaft_k'), 'Values', place);
heavy = isnumeric(in.md_kg) && isscalar(in.md_kg) && in.md_kg > 0;
if overhung
    s(end + 1) = gbd.calc.step(none, say('storyshaft_6_disc_only'), '60/(2 π) sqrt(1000 «k»/«m_d»)', 'n_crit');
else
    if heavy
        s(end + 1) = gbd.calc.step(none, say('storyshaft_6_disc'), '60/(2 π) sqrt(1000 «k»/«m_d»)', 'n_disc');
    end
    s(end + 1) = way(none, say('storyshaft_6_own'), '«\rho» «A»/10^6', 'm_L', 'kg/m', 'mL', SHAPE);
    s(end + 1) = gbd.calc.step(none, none, '60/(2 π) (1000 π/«L»)^2 sqrt(«E» «I»/(10^6 «m_L»))', 'n_shaft');
    if heavy
        s(end + 1) = gbd.calc.step(none, say('storyshaft_6_both'), '1/sqrt(1/«n_{disc}»^2 + 1/«n_{shaft}»^2)', 'n_crit');
    else
        s(end + 1) = gbd.calc.step(none, say('storyshaft_6_no_disc'), '«n_{shaft}»', 'n_crit');
    end
end
s(end + 1) = gbd.calc.step(none, say('storyshaft_6_limit'), '«k_{crit}» «k_{cont}» «n»', 'n_lim');

% ---- the deflection
if overhung
    s(end + 1) = gbd.calc.step(say('storyshaft_7_title'), say('storyshaft_7_tip'), ...
        '«F_r» «a»^2 («L» + «a»)/(3 «E» «I»)', 'y_load');
    s(end + 1) = gbd.calc.step(none, say('storyshaft_7_slope'), '«F_r» «a» «L»/(3 «E» «I»)', 'theta_B');
else
    s(end + 1) = gbd.calc.step(say('storyshaft_7_title'), say('storyshaft_7_load'), ...
        '«F_r» «x»^2 («L» - «x»)^2/(3 «E» «I» «L»)', 'y_load', none, 'Values', place);
    s(end + 1) = gbd.calc.step(none, say('storyshaft_7_slope'), ...
        '«F_r» «x» («L» - «x») (2 «L» - «x»)/(6 «E» «I» «L»)', 'theta_A', none, 'Values', place);
    s(end + 1) = gbd.calc.step(none, none, '«F_r» «x» («L» - «x») («L» + «x»)/(6 «E» «I» «L»)', 'theta_B', ...
        none, 'Values', place);
end

Y = struct();
name = @(id) say(['storyshaft_' id '_name']);
t = gbd.calc.shared.verdict(say('storyshaft_part'), out.checks, {'n_f', name('n_f'), 'safety', 'main'
    'n_y', name('n_y'), 'safety', 'main'
    'n_u', name('n_u'), 'safety', 'main'
    'critical', name('critical'), 'value', 'side'
    'deflection', name('deflection'), 'value', 'side'
    'slope', name('slope'), 'value', 'side'});
[Y.lead_tr, Y.lead_en] = t{:};
[Y.purpose_tr, Y.purpose_en] = pair(say('storyshaft_purpose_1'), say('storyshaft_purpose_2'));
Y.steps = s;
for id = {'n_f', 'n_y', 'n_u', 'critical', 'deflection', 'slope'}
    Y.meaning.(id{1}) = gbd.calc.meaning(['storyshaft_' id{1}]);
end
k_ult = in.kult;
if isempty(k_ult)
    k_ult = NaN;                    % then the check is not evaluated and says neither
end
Y.meaning.n_u = gbd.calc.meaning('storyshaft_n_u', k_ult);
[Y.limits_tr, Y.limits_en] = pair(say('storyshaft_limit_1'), say('storyshaft_limit_2'));
Y.unused = {'a_mm', 'ytiplim_mm'};
if overhung
    Y.unused = {'x_mm', 'ylim_mm', 'rho_kgm3'};
end
end

function tpl = sizeFormula(d)
% The size factor by the diameter; '' outside the range of its relation, where the step
% says that the value is held.
tpl = '';
if isempty(d) || isnan(d)
    return
elseif d >= 2.79 && d <= 51
    tpl = '1.24 «d_o»^-0.107';
elseif d > 51 && d <= 254
    tpl = '1.51 «d_o»^-0.157';
end
end

function [tr, en] = pair(varargin)
% The texts {tr, en} as a list per language.
tr = cellfun(@(t) t{1}, varargin, 'UniformOutput', false);
en = cellfun(@(t) t{2}, varargin, 'UniformOutput', false);
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
