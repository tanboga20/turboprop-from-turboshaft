function Y = story(in, out)
%STORY What the planetary stage calculation does, step by step, for its report.
%   Y = gbd.calc.planetary.story(in, out) for the inputs in and their result out
%   (gbd.calc.planetary.compute), with the fields of gbd.calc.tell. The two meshes, sun and
%   planet, planet and ring, are told with the same formulas and the values of each. The
%   texts: data/strings/storyplanetary.csv.

none = {'', ''};
ids = {out.rows.id};
has = @(id) any(strcmp(ids, id)) && ~isnan(out.rows(strcmp(ids, id)).value);
of = @(varargin) gbd.calc.shared.valuesOf(out, varargin{:});
s = gbd.calc.step();
way = @(title, text, tpl, symbol, unit, label, values) gbd.calc.step(title, text, tpl, '', none, 'Symbol', symbol, ...
    'Unit', unit, 'Label', say(label), 'Values', values);

% ---- how the stage turns
if has('n_c')
    s(end + 1) = gbd.calc.step(say('1_title'), say('1_text'), '1 + «z_r»/«z_s»', 'i');
    s(end + 1) = gbd.calc.step(none, say('1_carrier'), '«n_s»/«i»', 'n_c');
    s(end + 1) = gbd.calc.step(none, say('1_planet'), '(«n_s» - «n_c») «z_s»/«z_p»', 'n_p_rel');
end

% ---- whether the planets fit
if has('gap') && has('asm_q')
    s(end + 1) = gbd.calc.step(say('2_title'), say('2_text'), '«z_r» - «z_s» - 2 «z_p»', 'coax_d');
    s(end + 1) = gbd.calc.step(none, say('2_assembly'), '(«z_s» + «z_r»)/«N»', 'asm_q');
    s(end + 1) = gbd.calc.step(none, say('2_centre'), '«m» («z_s» + «z_p»)/2', 'a');
    s(end + 1) = gbd.calc.step(none, say('2_tip'), '«m» («z_p» + 2)', 'd_ap');
    s(end + 1) = gbd.calc.step(none, say('2_gap'), '2 «a» sin(180°/«N») - «d_{ap}»', 'gap');
end

% ---- the load
if has('F_t')
    s(end + 1) = gbd.calc.step(say('3_title'), say('3_text'), '2000 «T_s»/(«N» «d_s»)', 'F_t');
end
if has('v_sp')
    s(end + 1) = gbd.calc.step(none, say('3_speed'), 'π «d_s» («n_s» - «n_c»)/60000', 'v_sp');
end

% ---- the life of the teeth over the mission
overMission = (isempty(in.ZNT) || isempty(in.YNT)) && has('S_H_full_sp');
if overMission
    s(end + 1) = gbd.calc.step(say('life_title'), say('life_text', gbd.calc.shared.short(in.L10req_h)));
end

% ---- the teeth, mesh by mesh
if has('sigma_H_sp')
    sun = in.zs <= in.zp;                           % gear 1 is the smaller of the two
    small = {'z_p', 'z_s'; 'z_s', 'z_p'};           % {larger, smaller} by sun
    pair = small(1 + ~sun, :);
    d = {'d_p', 'd_s'};
    s = mesh(s, 'sp', pair{:}, d{1 + sun}, '+', sun + 1);
end
if has('sigma_H_pr')
    s = mesh(s, 'pr', 'z_r', 'z_p', 'd_p', '-', 1);
end

% ---- the planet bearing
if has('C') && has('L10_mis')
    s(end + 1) = gbd.calc.step(say('6_title'), say('6_text'), '«m» («z_p» - 2.5 - 2 «h_{rim}/m»)', 'D_or');
    s(end + 1) = gbd.calc.step(none, say('6_roller'), '«D_w/D_{or}» «D_{or}»', 'D_w');
    s(end + 1) = gbd.calc.step(none, say('6_rating'), '1.1 «f_c» «L_w»^(7/9) «Z»^(3/4) «D_w»^(29/27)', 'C');
    s(end + 1) = gbd.calc.step(none, say('6_gear'), '2 «F_t» «K_\gamma»', 'F_gear');
    s(end + 1) = gbd.calc.step(none, say('6_spin'), '«m_p» «a»/1000 * (2 π «n_c»/60)^2', 'F_c');
    s(end + 1) = gbd.calc.step(none, say('6_load'), 'sqrt(«F_{gear}»^2 + «F_c»^2)', 'P100');
    s(end + 1) = gbd.calc.step(none, say('6_life'), '(«C»/«P_{100}»)^(10/3) * 10^6/(60 «n_{p,rel}»)', 'L10_100');
    s(end + 1) = gbd.calc.step(none, say('6_mission', gbd.calc.shared.short(out.rows(strcmp(ids, 'L10_mis')).value)));
    s(end + 1) = gbd.calc.step(none, say('6_static'), ...
        '«C_0»/sqrt((«F_{gear}» «K_{st}»)^2 + («F_c» «k_{os}»^2)^2)', 's0');
end
if isfinite(out.headline.value)
    s(end + 1) = gbd.calc.step(say('7_title'), say('7_text', gbd.calc.shared.short(out.headline.value, 1)));
    if overMission
        least = @(start) gbd.calc.shared.short(min([out.rows(startsWith(ids, start) & contains(ids, '_full_')).value]));
        s(end + 1) = gbd.calc.step(none, say('7_full', least('S_H'), least('S_F')));
    end
end
if has('d_br')
    s(end + 1) = gbd.calc.step(say('8_title'), say('8_text'), '«m» «z_r» cos(«\alpha_n»°)', 'd_br');
    s(end + 1) = gbd.calc.step(none, say('8_sweep'));
end

unused = {};
if ~strcmp(char(in.planet_steel), 'own')
    unused = {'brg_steel_a'};
end
main = {'S_H_sp', 'pit_sp'; 'S_F1_sp', 'root_sp'; 'S_F2_sp', 'root_sp'; 'S_H_sp_st', 'pit_sp_st'; 'S_F1_sp_st', 'root_sp_st'
    'S_F2_sp_st', 'root_sp_st'; 'S_H_pr', 'pit_pr'; 'S_F1_pr', 'root_pr'; 'S_F2_pr', 'root_pr'; 'S_H_pr_st', 'pit_pr_st'
    'S_F1_pr_st', 'root_pr_st'; 'S_F2_pr_st', 'root_pr_st'};
names = [main, repmat({'safety', 'main'}, size(main, 1), 1); {'L10_mis', 'life', 'value', 'main'
    's0', 'static', 'safety', 'side'; 'assembly', 'assembly', 'flag', 'side'; 'coaxial', 'coaxial', 'flag', 'side'
    'neighbour', 'gap', 'flag', 'side'; 'post_gap', 'post', 'flag', 'side'; 'undercut_s', 'undercut', 'flag', 'side'
    'undercut_p', 'undercut', 'flag', 'side'; 'ring_tip', 'clash', 'flag', 'side'; 'ring_root_form', 'clash', 'flag', 'side'
    'mesh_sweep', 'clash', 'flag', 'side'; 'rim', 'rim', 'flag', 'side'; 'v_sp', 'v', 'value', 'side'}];
names(:, 2) = cellfun(@(id) say(['name_' id]), names(:, 2), 'UniformOutput', false);
meaning = [main(:, 1), regexprep(regexprep(main(:, 1), '_(sp|pr)', ''), '^S_F[12]', 'S_F')];   % S_H, S_F, S_H_st, S_F_st
Y = gbd.calc.tell('storyplanetary', gbd.calc.shared.verdict(say('part'), out.checks, names), s, ...
    [meaning; {'L10_mis', 'life'; 'Lnm', 'tilt'; 's0', 'static'; 'assembly', 'assembly'; 'coaxial', 'coaxial'; 'neighbour', 'gap'
    'post_gap', 'post'; 'undercut_s', 'undercut'; 'undercut_p', 'undercut'; 'ring_tip', 'ringtip'
    'ring_root_form', 'ringroot'; 'mesh_sweep', 'sweep'; 'rim', 'rim'; 'v_sp', 'v'}], unused);

    function s = mesh(s, t, larger, smaller, d1, sign, planet)
        % The steps of mesh t ('sp', 'pr'): the tooth counts of its two gears, the pitch
        % diameter of the smaller, the sign of the curvatures and which gear is the planet.
        row = @(varargin) of(strcat(varargin, ['_' t]));
        s(end + 1) = way(say([t '_title']), say([t '_text']), ['«' larger '»/«' smaller '»'], 'u', '–', 'u', cell(0, 5));
        u = {'u', in.(strrep(larger, '_', '')) / in.(strrep(smaller, '_', '')), '–'};
        u(4:5) = say('u');
        s(end + 1) = gbd.calc.step(none, say([t '_sigma']), ['«Z_H» «Z_E» «Z_\epsilon» sqrt(«F_t»/(«' d1 '» «b») * («u» ' ...
            sign ' 1)/«u») sqrt(«K_A» «K_\gamma» «K_v» «K_{H\beta}» «K_{H\alpha}»)'], ['sigma_H_' t], none, 'Values', ...
            [row('Z_H', 'Z_eps'); u]);
        ring = strcmp(t, 'pr');
        mates = {'s', 'p'};                         % gears 1 and 2 of the mesh
        if ring
            mates = {'p', 'r'};
        elseif planet == 1
            mates = {'p', 's'};
        end
        [limH, zst] = deal('\sigma_{Hlim}', 'Z_{NT,st}');
        if ring
            [limH, zst] = deal('\sigma_{Hlim,r}', 'Z_{NT,st,r}');
        end
        s(end + 1) = gbd.calc.step(none, say([t '_S_H']), ['min(«\sigma_{Hlim}» «Z_{NT,' mates{1} '}»/«Z_B», «' limH '» «Z_{NT,' ...
            mates{2} '}»/«Z_D») «Z_{LvR}»/«\sigma_H»'], ['S_H_' t], none, 'Values', ...
            [row('Z_B', 'Z_D', 'sigma_H'); of({['Z_NT_' mates{1}], ['Z_NT_' mates{2}]})]);
        s(end + 1) = gbd.calc.step(none, say([t '_S_H_st']), ['min(«\sigma_{Hlim}» «Z_{NT,st}»/«Z_B», «' limH '» «' zst ...
            '»/«Z_D») «Z_{LvR}»/(«\sigma_H» sqrt(«K_{st}»))'], ['S_H_' t '_st'], none, 'Values', row('Z_B', 'Z_D', 'sigma_H'));
        text = say([t '_root']);
        for k = 1:2
            n = sprintf('%d', k);
            if ~has(['sigma_F' n '_' t])
                continue
            end
            [rim, turn] = deal('');
            if k == planet
                turn = ' «Y_{M,p}»';
                if has('Y_B')
                    rim = ' «Y_B»';
                end
            end
            [limF, yst] = deal('\sigma_{Flim}', 'Y_{NT,st}');
            if ring && k == 2
                [limF, yst] = deal('\sigma_{Flim,r}', 'Y_{NT,st,r}');
            end
            s(end + 1) = gbd.calc.step(none, text, ['«F_t»/(«b» «m») «Y_{FS' n '}» «Y_\epsilon»' rim ' «K_A» «K_\gamma» «K_v» ' ...
                '«K_{F\beta}» «K_{H\alpha}»'], ['sigma_F' n '_' t], none, 'Values', row(['Y_FS' n], 'Y_eps', 'K_Fbeta')); %#ok<AGROW>
            s(end + 1) = gbd.calc.step(none, none, ['2 «' limF '» «Y_{NT,' mates{k} '}»' turn ...
                ' «Y_X»/«\sigma_{F' n '}»'], ['S_F' n '_' t], none, 'Values', ...
                [row(['sigma_F' n]); of({['Y_NT_' mates{k}]})]); %#ok<AGROW>
            s(end + 1) = gbd.calc.step(none, none, ['2 «' limF '» «' yst '»' turn '/(«K_{st}» «\sigma_{F' n '}»)'], ...
                ['S_F' n '_' t '_st'], none, 'Values', row(['sigma_F' n])); %#ok<AGROW>
            text = none;
        end
    end
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['storyplanetary_' key], varargin{:});
end
