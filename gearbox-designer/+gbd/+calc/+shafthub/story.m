function Y = story(in, out)
%STORY What the shaft-hub joint calculation does, step by step, for its report.
%   Y = gbd.calc.shafthub.story(in, out) for the inputs in and their result out
%   (gbd.calc.shafthub.compute), with the fields of gbd.calc.tell, for the chosen joint: a
%   spline, a parallel key or an interference fit. The texts: data/strings/storyshafthub.csv.

none = {'', ''};
kind = char(in.joint);
ids = {out.rows.id};
has = @(id) any(strcmp(ids, id));
s = gbd.calc.step();
way = @(text, tpl, symbol, unit, label) gbd.calc.step(none, text, tpl, '', none, 'Symbol', symbol, 'Unit', unit, ...
    'Label', say(label));
table = [{'p_{tab}', in.pall_MPa, 'MPa'}, say('ptab')];

switch kind
    case 'spline'
        names = {'spline_pressure', 'pressure', 'value', 'main'; 'spline_tooth_shear', 'tooth', 'value', 'main'
            'spline_shaft_shear', 'twist', 'value', 'main'};
        if has('sigma_t')
            names = [names; {'spline_hub_tension', 'burst', 'value', 'main'; 'spline_hub_shear', 'hubtwist', 'value', 'main'}];
        end
        if has('h_w')
            root = {'1.5', '1.8'};
            s(end + 1) = gbd.calc.step(say('sp_1_title'), say('sp_1_text'), '«m» «z_s»', 'D');
            s(end + 1) = gbd.calc.step(none, say('sp_1_height'), '(«m» («z_s» + 1) - «m» («z_s» - 1))/2', 'h_w');
            s(end + 1) = gbd.calc.step(none, say('sp_1_root'), ['«m» («z_s» - ' ...
                root{1 + strcmp(char(in.spline_root), 'fillet')} ') - «es_v»/tan(30°)'], 'D_ie');
        end
        if has('p')
            s(end + 1) = gbd.calc.step(say('sp_2_title'), say('sp_2_text'), '2000 «T»/«D»', 'F_t');
            s(end + 1) = gbd.calc.step(none, say('sp_2_pressure'), '«F_t»/(«z_s» «h_w» «L» «K_{\phi}»)', 'p');
            s(end + 1) = gbd.calc.step(none, say('sp_2_tooth'), '«F_t»/(«z_s» «S» «L» «K_{\phi}»)', 'tau_tooth');
            s(end + 1) = gbd.calc.step(none, say('sp_2_twist'), '16000 «T» «D_{ie}»/(π («D_{ie}»^4 - «d_i»^4))', 'tau_shaft');
            if has('sigma_t')
                round_ = {'1.5', '1.8'};
                s(end + 1) = gbd.calc.step(say('sp_3_title'), say('sp_3_root'), ['«m» («z_s» + ' ...
                    round_{1 + strcmp(char(in.spline_root), 'fillet')} ')'], 'D_ei');
                s(end + 1) = gbd.calc.step(none, say('sp_3_push'), '«F_t» tan(30°)/(π «D» «L»)', 'p_r');
                s(end + 1) = gbd.calc.step(none, say('sp_3_hoop'), ...
                    '«p_r» («D_{hub}»^2 + «D_{ei}»^2)/(«D_{hub}»^2 - «D_{ei}»^2)', 'sigma_h');
                s(end + 1) = gbd.calc.step(none, say('sp_3_bend'), '4000 «T»/(1.5 «D»^2 «L»)', 'sigma_b');
                s(end + 1) = gbd.calc.step(none, say('sp_3_sum'), '«\sigma_h» + «\sigma_b»', 'sigma_t');
                s(end + 1) = gbd.calc.step(none, say('sp_3_twist'), ...
                    '16000 «T» «D_{hub}»/(π («D_{hub}»^4 - «D_{ei}»^4))', 'tau_h');
            end
            s(end + 1) = gbd.calc.step(say('allow_title'), say('allow_text'), 'min(«p_{tab}», «R_e»/«S_{min}»)', 'p_all', ...
                none, 'Values', table);
            s(end + 1) = way(say('allow_shear'), '«R_e»/(sqrt(3) «S_{min}»)', '\tau_{all}', 'MPa', 'tauall');
        end
    case 'key'
        names = {'key_hub', 'hub', 'value', 'main'; 'key_shaft', 'shaft', 'value', 'main'; 'key_shear', 'shear', 'value', 'main'};
        if has('p_hub')
            length = '«l»';
            if strcmp(char(in.key_form), 'A')
                length = '«l» - «b»';
            end
            s(end + 1) = gbd.calc.step(say('key_1_title'), say(['key_1_text_' char(in.key_form)]), length, 'l_tr');
            s(end + 1) = gbd.calc.step(say('key_2_title'), say('key_2_text'), ...
                '2000 «T»/(«d» («h» - «t_1») «l_{tr}»)', 'p_hub');
            s(end + 1) = gbd.calc.step(none, say('key_2_shaft'), '2000 «T»/(«d» «t_1» «l_{tr}»)', 'p_shaft');
            s(end + 1) = gbd.calc.step(none, say('key_2_shear'), '2000 «T»/(«d» «b» «l_{tr}»)', 'tau_key');
            s(end + 1) = gbd.calc.step(say('allow_title'), say('allow_text_key'), ...
                'min(«p_{tab}», «R_e»/«S_{min}», 0.6 «R_{m,k}»/«S_{min}»)', 'p_all', none, 'Values', table);
            s(end + 1) = gbd.calc.step(none, say('allow_shear_key'), '0.6 «R_{m,k}»/(sqrt(3) «S_{min}»)', 'tau_all_key');
        end
    otherwise
        names = {'press_slip', 'slip', 'safety', 'main'; 'press_hub_stress', 'hubstress', 'value', 'main'
            'press_shaft_stress', 'shaftstress', 'value', 'main'; 'press_interference', 'loose', 'flag', 'side'};
        if has('p_min')
            s(end + 1) = gbd.calc.step(say('press_1_title'), say('press_1_text'), '(«es» - «EI»)/1000', 'U_max');
            s(end + 1) = gbd.calc.step(none, none, '(«ei» - «ES»)/1000', 'U_min');
            s(end + 1) = gbd.calc.step(none, say('press_1_smooth'), '«s_{sm}» («Rz_A» + «Rz_I»)/1000', 'dU');
            s(end + 1) = gbd.calc.step(none, none, '«U_{min}» - «\Delta U»', 'Uw_min');
            s(end + 1) = gbd.calc.step(none, none, '«U_{max}» - «\Delta U»', 'Uw_max');
            s(end + 1) = gbd.calc.step(say('press_2_title'), say('press_2_text'), '«D_F»/«D_{Aa}»', 'Q_A');
            s(end + 1) = gbd.calc.step(none, none, '«D_{Ii}»/«D_F»', 'Q_I');
            s(end + 1) = way(say('press_2_give'), ['«D_F» (((1 + «Q_A»^2)/(1 - «Q_A»^2) + «\nu_A»)/«E_A» + ' ...
                '((1 + «Q_I»^2)/(1 - «Q_I»^2) - «\nu_I»)/«E_I»)'], 'k_{fit}', 'mm/MPa', 'give');
            s(end + 1) = gbd.calc.step(none, say('press_2_pressure'), '«U_{w,min}»/«k_{fit}»', 'p_min');
            s(end + 1) = gbd.calc.step(none, none, '«U_{w,max}»/«k_{fit}»', 'p_max');
            s(end + 1) = gbd.calc.step(say('press_3_title'), say('press_3_text'), ...
                '«\mu» «p_{min}» π «D_F»^2 «L_F»/2000', 'T_min');
            s(end + 1) = gbd.calc.step(say('press_4_title'), say('press_4_text'), '2 «p_{max}»/(1 - «Q_A»^2)', 'sigma_hub');
            if in.DIi_mm > 0
                s(end + 1) = gbd.calc.step(none, say('press_4_hollow'), '2 «p_{max}»/(1 - «Q_I»^2)', 'sigma_shaft');
            else
                s(end + 1) = gbd.calc.step(none, say('press_4_solid'), '«p_{max}»', 'sigma_shaft');
            end
            s(end + 1) = gbd.calc.step(say('press_5_title'), say('press_5_text'), ...
                '20 + («U_{max}» + «s_{clr}/D_F» «D_F»)/(«\alpha_A» «D_F»)', 'T_joint');
        end
end

names(:, 2) = cellfun(@(id) say(['name_' id]), names(:, 2), 'UniformOutput', false);
meaning = {'spline_pressure', 'pressure'; 'spline_tooth_shear', 'tooth'; 'spline_shaft_shear', 'twist'; 'key_hub', 'hub'
    'spline_hub_tension', 'burst'; 'spline_hub_shear', 'hubtwist'
    'key_shaft', 'shaft'; 'key_shear', 'shear'; 'press_interference', 'loose'; 'press_slip', 'slip'
    'press_hub_stress', 'hubstress'; 'press_shaft_stress', 'shaftstress'};
own = struct('spline', {{'m_mm', 'z', 'Ls_mm', 'spline_root', 'esv_mm', 'Kphi', 'dis_mm', 'Smin', 'pall_MPa', 'Dh_mm', 'sigt_MPa'}}, ...
    'key', {{'dk_mm', 'lk_mm', 'key_form', 'Rmk_MPa', 'Smin', 'pall_MPa'}}, ...
    'press', {{'DF_mm', 'DAa_mm', 'DIi_mm', 'LF_mm', 'fit_hole', 'fit_shaft', 'ES_um', 'EI_um', 'es_um', 'ei_um', ...
    'RzA_um', 'RzI_um', 'smooth', 'clear_rel', 'EA_MPa', 'EI_MPa', 'nuA', 'nuI', 'mu', 'alphaA', 'Sslip'}});
every = struct2cell(own);
unused = setdiff(unique([every{:}], 'stable'), own.(kind), 'stable');
Y = gbd.calc.tell('storyshafthub', gbd.calc.shared.verdict(say(['part_' kind]), out.checks, names), s, meaning, unused);
t = say(['purpose_' kind]);
[Y.purpose_tr{end + 1}, Y.purpose_en{end + 1}] = t{:};
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['storyshafthub_' key], varargin{:});
end
