function Y = story(in, out)
%STORY What the plain bearing calculation does, step by step, for its report.
%   Y = gbd.calc.plainbearing.story(in, out) for the inputs in and their result out
%   (gbd.calc.plainbearing.compute), with the fields of gbd.calc.tell. The eccentricity
%   comes from the numerical solution of the film and is told, not derived. The texts:
%   data/strings/storyplainbearing.csv.

none = {'', ''};
ids = {out.rows.id};
has = @(id) any(strcmp(ids, id)) && isfinite(out.rows(strcmp(ids, id)).value);
force = strcmp(char(in.pb_feed), 'force_feed');
s = gbd.calc.step();
way = @(text, tpl, symbol, unit, label) gbd.calc.step(none, text, tpl, '', none, 'Symbol', symbol, 'Unit', unit, ...
    'Label', say(label));

if has('pbar')
    s(end + 1) = gbd.calc.step(say('1_title'), say('1_text'), '«F»/(«D» «B»)', 'pbar');
end
if has('U_J')
    s(end + 1) = gbd.calc.step(none, say('1_speed'), 'π «D» abs(«n_J» - «n_B»)/60000', 'U_J');
end
if has('omega_h')
    s(end + 1) = gbd.calc.step(none, say('1_omega'), '2 π abs(«n_J» + «n_B» - 2 «n_F»)/60', 'omega_h');
end
if has('hmin')
    if force
        s(end + 1) = gbd.calc.step(say('2_title'), say('2_text'), '(«T_{en}» + «T_{ex}»)/2', 'T_eff');
    else
        s(end + 1) = gbd.calc.step(say('2_title'), say('2_text_convection'), '«T_B»', 'T_eff');
    end
    s(end + 1) = gbd.calc.step(none, say('2_clearance'), '«\psi» + 1000 («\alpha_B» - «\alpha_J») («T_{eff}» - 20)', 'psi_eff');
    s(end + 1) = gbd.calc.step(say('3_title'), say('3_text'), ...
        '«F» «\psi_{eff}»^2/(«D» «B» «\eta_{eff}» «\omega_h»)', 'So');
    s(end + 1) = gbd.calc.step(none, say('3_eps', gbd.calc.shared.short(out.rows(strcmp(ids, 'eps')).value)));
    s(end + 1) = gbd.calc.step(none, say('3_film'), '«D» «\psi_{eff}» (1 - «\epsilon»)/2', 'hmin');
    s(end + 1) = gbd.calc.step(say('4_title'), say('4_text'), ...
        'π/(«So» sqrt(1 - «\epsilon»^2)) + «\epsilon»/2 * sin(«\beta»°)', 'fpsi');
    s(end + 1) = gbd.calc.step(none, none, '«f/\psi_{eff}» «\psi_{eff}»/1000', 'f');
    s(end + 1) = gbd.calc.step(none, say('4_loss'), '«f» «F» «D» «\omega_h»/2000', 'Pf');
    if force
        s(end + 1) = gbd.calc.step(say('5_title'), say('5_text'), '«Q_3» + «Q_p»', 'Q');
        s(end + 1) = way(say('5_rise'), '60000 «P_f»/(«\rho c_p» «Q»)', '\Delta T', 'K', 'dT');
    else
        s(end + 1) = gbd.calc.step(say('5_title'), say('5_text_convection'));
        s(end + 1) = way(say('5_rise_convection'), '«P_f»/(«k_A» «A»)', '\Delta T', 'K', 'dTair');
    end
    s(end + 1) = gbd.calc.step(none, say('5_loop'));
    L = gbd.calc.plainbearing.limits();
    s(end + 1) = gbd.calc.step(say('6_title'), say('6_text'), ...
        '«\rho» «U» «D» «\psi_{eff}»/(2*10^6 «\eta_{eff}»)', 'Re', none, 'Values', [{'\rho', L.rho, 'kg/m³'}, say('rho')]);
    s(end + 1) = gbd.calc.step(none, say('6_limit'), '41.3 sqrt(1000/«\psi_{eff}»)', 'Re_cr');
end

unused = {'A_m2', 'kA', 'Tamb_C'};
if ~force
    unused = {'rhoc', 'Ten_C', 'pen_MPa', 'dL_mm'};
end
Y = gbd.calc.tell('storyplainbearing', leadOf(out), s, {'hmin', 'hmin'; 'pbar', 'pbar'; 'temperature', 'temperature'
    'laminar', 'laminar'; 'eps_range', 'eps'}, unused);
end

function t = leadOf(out)
% How thick the film is, and whether the bearing holds.
c = @(id) out.checks(strcmp({out.checks.id}, id));
if strcmp(c('hmin').state, 'not_evaluated')
    t = say('lead_open');
    return
end
t = say('lead', gbd.calc.shared.short(c('hmin').value, c('hmin').limit), c('hmin').limit);
bad = {out.checks(strcmp({out.checks.state}, 'finding')).id};
if isempty(bad)
    t = strcat(say('lead_good'), {' '}, t);
else
    t = strcat(say(['lead_' bad{1}]), {' '}, t);
end
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['storyplainbearing_' key], varargin{:});
end
