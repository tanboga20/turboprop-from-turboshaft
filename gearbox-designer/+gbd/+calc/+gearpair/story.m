function Y = story(in, out)
%STORY What the gear pair calculation does, step by step, for its report.
%   Y = gbd.calc.gearpair.story(in, out) for the inputs in and their result out
%   (gbd.calc.gearpair.compute), with the fields of gbd.calc.tell. An internal pair takes its
%   own signs; the tooth root is told by the method the result holds: the tooth form and
%   stress correction factors of ISO 6336-3 Method B, or the one factor of the simple
%   method. The texts: data/strings/storygearpair.csv.

none = {'', ''};
ids = {out.rows.id};
has = @(id) any(strcmp(ids, id)) && ~isnan(out.rows(strcmp(ids, id)).value);
internal = strcmp(char(in.pair_type), 'internal');
plus = '+';
if internal
    plus = '-';
end
given = @(id) ~isempty(in.(id));
s = gbd.calc.step();
way = @(title, text, tpl, symbol, unit, label) gbd.calc.step(title, text, tpl, '', none, 'Symbol', symbol, ...
    'Unit', unit, 'Label', say(label));

if has('aw')
    % ---- the size of the teeth
    s(end + 1) = gbd.calc.step(say('1_title'), say('1_text'), 'atan(tan(«\alpha_n»°)/cos(«\beta»°)) 180/π', 'alpha_t');
    for k = {'1', '2'}
        s(end + 1) = gbd.calc.step(none, none, ['«z_' k{1} '» «m_n»/cos(«\beta»°)'], ['d' k{1}]); %#ok<AGROW>
    end
    s(end + 1) = gbd.calc.step(none, say('1_base'), '«d_1» cos(«\alpha_t»°)', 'db1');
    s(end + 1) = gbd.calc.step(none, none, '«d_2» cos(«\alpha_t»°)', 'db2');
    s(end + 1) = gbd.calc.step(none, say(['1_centre_' char(in.pair_type)]), ['(«d_2» ' plus ' «d_1»)/2'], 'a');
    if given('aw_mm')
        s(end + 1) = gbd.calc.step(none, say('1_given'), 'acos(«a» cos(«\alpha_t»°)/«a_w») 180/π', 'alpha_wt');
    elseif in.x1 == 0 && in.x2 == 0
        s(end + 1) = gbd.calc.step(none, say('1_noshift'), '«\alpha_t»', 'alpha_wt');
    else
        s(end + 1) = way(none, say('1_shift'), ['tan(«\alpha_t»°) - «\alpha_t» π/180 + 2 tan(«\alpha_n»°) («x_2» ' ...
            plus ' «x_1»)/(«z_2» ' plus ' «z_1»)'], 'inv \alpha_{wt}', 'rad', 'inv');
        s(end + 1) = gbd.calc.step(none, say('1_aw'), '«a» cos(«\alpha_t»°)/cos(«\alpha_{wt}»°)', 'aw');
    end
    if ~given('da1_mm')
        s(end + 1) = gbd.calc.step(none, say('1_tip'), '«d_1» + 2 «m_n» («h_{aP}^*» + «x_1»)', 'da1');
    end
    if ~given('da2_mm')
        s(end + 1) = gbd.calc.step(none, none, ['«d_2» ' plus ' 2 «m_n» («h_{aP}^*» ' plus ' «x_2»)'], 'da2');
    end

    % ---- how many teeth share the load
    e = '(sqrt((«d_{a1}»/2)^2 - («d_{b1}»/2)^2) + sqrt((«d_{a2}»/2)^2 - («d_{b2}»/2)^2) - «a_w» sin(«\alpha_{wt}»°))';
    if internal
        e = '(sqrt((«d_{a1}»/2)^2 - («d_{b1}»/2)^2) - sqrt((«d_{a2}»/2)^2 - («d_{b2}»/2)^2) + «a_w» sin(«\alpha_{wt}»°))';
    end
    s(end + 1) = gbd.calc.step(say('2_title'), say('2_text'), [e '/(π «m_n» cos(«\alpha_t»°)/cos(«\beta»°))'], 'eps_alpha');
    if in.beta_deg > 0
        s(end + 1) = gbd.calc.step(none, say('2_helix'), '«b» sin(«\beta»°)/(π «m_n»)', 'eps_beta');
    end
end

% ---- the forces
if has('Ft')
    s(end + 1) = gbd.calc.step(say('3_title'), say('3_text'), '2000 «T_1»/«d_1»', 'Ft');
    s(end + 1) = gbd.calc.step(none, say('3_radial'), '«F_t» sin(«\alpha_{wt}»°)/cos(«\alpha_t»°)', 'Fr');
    if in.beta_deg > 0
        s(end + 1) = gbd.calc.step(none, say('3_axial'), '«F_t» tan(«\beta»°)', 'Fa');
    end
end
if has('v') && has('d1')
    s(end + 1) = gbd.calc.step(none, say('3_speed'), 'π «d_1» «n_1»/60000', 'v');
end

% ---- the contact of the flanks
if has('sigma_H')
    s(end + 1) = way(say('4_title'), say('4_text'), 'atan(tan(«\beta»°) cos(«\alpha_t»°)) 180/π', '\beta_b', '°', 'beta_b');
    s(end + 1) = gbd.calc.step(none, none, ['sqrt(2 cos(«\beta_b»°) cos(«\alpha_{wt}»°)/' ...
        '(cos(«\alpha_t»°)^2 sin(«\alpha_{wt}»°)))'], 'Z_H');
    if in.beta_deg > 0 && out.rows(strcmp(ids, 'eps_beta')).value >= 1
        s(end + 1) = gbd.calc.step(none, say('4_eps'), 'sqrt(1/«\epsilon_\alpha»)', 'Z_eps');
    else
        s(end + 1) = gbd.calc.step(none, say('4_eps'), ...
            'sqrt((4 - «\epsilon_\alpha»)/3 * (1 - «\epsilon_\beta») + «\epsilon_\beta»/«\epsilon_\alpha»)', 'Z_eps');
    end
    s(end + 1) = way(none, say('4_ratio'), '«z_2»/«z_1»', 'u', '–', 'u');
    s(end + 1) = gbd.calc.step(none, say('4_sigma'), ['«Z_H» «Z_E» «Z_\epsilon» «Z_\beta» sqrt(«F_t»/(«d_1» «b») * («u» ' ...
        plus ' 1)/«u») sqrt(«K_A» «K_\gamma» «K_v» «K_{H\beta}» «K_{H\alpha}»)'], 'sigma_H');
    s(end + 1) = gbd.calc.step(say('5_title'), say('5_text'), ...
        '«\sigma_{Hlim1}» «Z_{NT1}» «Z_{LvR}»/(«Z_B» «\sigma_H»)', 'S_H1');
    s(end + 1) = gbd.calc.step(none, none, '«\sigma_{Hlim2}» «Z_{NT2}» «Z_{LvR}»/(«Z_D» «\sigma_H»)', 'S_H2');
    s(end + 1) = gbd.calc.step(none, say('5_least'), 'min(«S_{H1}», «S_{H2}»)', 'S_H');

    % ---- the root of the teeth
    s(end + 1) = way(say('6_title'), say('6_text'), 'max(abs(«d_{a1}» - «d_{f1}»), abs(«d_{f2}» - «d_{a2}»))/2', ...
        'h', 'mm', 'h');
    s(end + 1) = way(none, say('6_width'), 'max(«b»/«h», 3)', 'r_b', '–', 'rb');
    s(end + 1) = gbd.calc.step(none, none, '«K_{H\beta}»^(«r_b»^2/(1 + «r_b» + «r_b»^2))', 'K_Fbeta');
end
load = '«K_A» «K_\gamma» «K_v» «K_{F\beta}» «K_{H\alpha}»';
byIso = has('Y_F1');
for k = {'1', '2'}
    if ~has(['sigma_F' k{1}])
        continue
    end
    text = none;
    if byIso && has(['Y_F' k{1}])
        if strcmp(k{1}, '1')
            text = say('6_iso');
        end
        tpl = ['«F_t»/(«b» «m_n») «Y_{F' k{1} '}» «Y_{S' k{1} '}» «Y_\beta» «Y_B» «Y_{DT}» ' load];
    else
        text = say('6_simple');
        if ~byIso && strcmp(k{1}, '2')
            text = none;
        end
        tpl = ['«F_t»/(«b» «m_n») «Y_{FS' k{1} '}» «Y_\epsilon» «Y_\beta» ' load];
    end
    s(end + 1) = gbd.calc.step(none, text, tpl, ['sigma_F' k{1}]); %#ok<AGROW>
end
title = say('7_title');
text = say('7_text');
for k = {'1', '2'}
    if has(['S_F' k{1}])
        s(end + 1) = gbd.calc.step(title, text, ['2 «\sigma_{Flim' k{1} '}» «Y_{NT' k{1} '}» «Y_{M' k{1} ...
            '}» «Y_X»/«\sigma_{F' k{1} '}»'], ['S_F' k{1}]); %#ok<AGROW>
        [title, text] = deal(none);
    end
end

% ---- the short-time torque
if has('S_H_st')
    s(end + 1) = gbd.calc.step(say('8_title'), say('8_text'), ['min(«\sigma_{Hlim1}» «Z_{NT1,st}»/«Z_B», ' ...
        '«\sigma_{Hlim2}» «Z_{NT2,st}»/«Z_D») «Z_{LvR}»/(«\sigma_H» sqrt(«K_{st}»))'], 'S_H_st');
end
text = say('8_root');
for k = {'1', '2'}
    if has(['S_F' k{1} '_st'])
        s(end + 1) = gbd.calc.step(none, text, ['2 «\sigma_{Flim' k{1} '}» «Y_{NT' k{1} ',st}» «Y_{M' k{1} ...
            '}»/(«K_{st}» «\sigma_{F' k{1} '}»)'], ['S_F' k{1} '_st']); %#ok<AGROW>
        text = none;
    end
end
if isfinite(out.headline.value)
    s(end + 1) = gbd.calc.step(say('9_title'), say('9_text'), ['min(min(«S_H», «S_{H,st}»)/«S_{H,min}», ' ...
        'min(«S_{F1}», «S_{F2}», «S_{F1,st}», «S_{F2,st}»)/«S_{F,min}»)']);
end

% ---- the shape of the teeth
if has('x_min1')
    s(end + 1) = gbd.calc.step(say('10_title'), say('10_text'), ...
        '«h_{fP}^*» - «\rho_{fP}^*» (1 - sin(«\alpha_n»°)) - «z_1» sin(«\alpha_t»°)^2/(2 cos(«\beta»°))', 'x_min1');
    start = '«a_w» sin(«\alpha_{wt}»°) - sqrt((«d_{a2}»/2)^2 - («d_{b2}»/2)^2)';
    if internal
        start = 'sqrt((«d_{a2}»/2)^2 - («d_{b2}»/2)^2) - «a_w» sin(«\alpha_{wt}»°)';
    end
    s(end + 1) = gbd.calc.step(none, say('10_start'), start, 'g_f1');
    s(end + 1) = gbd.calc.step(none, say('10_tip'));
end
if has('jn')
    s(end + 1) = way(say('11_title'), say('11_text'), 'atan(tan(«\beta»°) cos(«\alpha_t»°)) 180/π', '\beta_b', '°', 'beta_b');
    s(end + 1) = gbd.calc.step(none, none, '«j_{wt}» cos(«\alpha_{wt}»°) cos(«\beta_b»°)', 'jn');
end

names = {'S_H', 'pit', 'safety', 'main'; 'S_F1', 'root1', 'safety', 'main'; 'S_F2', 'root2', 'safety', 'main'
    'S_H_st', 'pit_st', 'safety', 'main'; 'S_F1_st', 'root1_st', 'safety', 'main'; 'S_F2_st', 'root2_st', 'safety', 'main'
    'v', 'v', 'value', 'side'; 'eps_alpha', 'eps', 'flag', 'side'; 'undercut1', 'undercut', 'flag', 'side'
    'undercut2', 'undercut', 'flag', 'side'; 'mesh_start1', 'interference', 'flag', 'side'
    'mesh_start2', 'interference', 'flag', 'side'; 'root_form1', 'interference', 'flag', 'side'
    'root_form2', 'interference', 'flag', 'side'; 'tip_base2', 'interference', 'flag', 'side'
    'trochoid2', 'interference', 'flag', 'side'; 'pointed1', 'pointed', 'flag', 'side'; 'pointed2', 'pointed', 'flag', 'side'
    'tip_thick1', 'thin', 'flag', 'side'; 'tip_thick2', 'thin', 'flag', 'side'; 'shift_sum', 'shift', 'flag', 'side'
    'backlash', 'backlash', 'flag', 'side'};
names(:, 2) = cellfun(@(id) say(['name_' id]), names(:, 2), 'UniformOutput', false);
unused = {};
if ~given('Asn1_mm') && ~given('Asn2_mm') && ~given('jmin_mm')
    unused = {'Asn1_mm', 'Asn2_mm', 'Aa_mm', 'jmin_mm'};
end
Y = gbd.calc.tell('storygearpair', gbd.calc.shared.verdict(say('part'), out.checks, names), s, ...
    {'S_H', 'S_H'; 'S_F1', 'S_F'; 'S_F2', 'S_F'; 'S_H_st', 'S_H_st'; 'S_F1_st', 'S_F_st'; 'S_F2_st', 'S_F_st'
    'v', 'v'; 'eps_alpha', 'eps'; 'undercut1', 'undercut'; 'undercut2', 'undercut'; 'mesh_start1', 'start'
    'mesh_start2', 'start'; 'root_form1', 'form'; 'root_form2', 'form'; 'tip_base2', 'tipbase'; 'trochoid2', 'trochoid'
    'pointed1', 'pointed'; 'pointed2', 'pointed'; 'tip_thick1', 'thin'; 'tip_thick2', 'thin'; 'shift_sum', 'shift'
    'backlash', 'backlash'}, unused);
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['storygearpair_' key], varargin{:});
end
