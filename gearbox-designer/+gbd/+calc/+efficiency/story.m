function Y = story(in, out)
%STORY What the efficiency calculation does, step by step, for its report.
%   Y = gbd.calc.efficiency.story(in, out) for the inputs in and their result out
%   (gbd.calc.efficiency.compute), with the fields of gbd.calc.tell. Of the meshes, the
%   bearings and the gears each the item with the largest loss is shown with its formulas;
%   the table of results has every item. The texts: data/strings/storyefficiency.csv.

none = {'', ''};
ids = {out.rows.id};
has = @(id) any(strcmp(ids, id));
value = @(id) out.rows(strcmp(ids, id)).value;
s = gbd.calc.step();

if has('eta')
    s(end + 1) = gbd.calc.step(say('1_title'), say('1_text'), '1000 «P» «f_T»/100', 'P_in');
    M = in.eff_mesh(in.eff_mesh.count > 0, :);
    B = in.eff_brg(in.eff_brg.count > 0, :);
    W = in.eff_disc(in.eff_disc.count > 0, :);
    f = in.fT_pct / 100;
    loss = @(first, n) arrayfun(@(k) value(sprintf('P_%d', k)), first + (1:n));

    % ---- the mesh with the largest loss
    [~, k] = max(loss(0, height(M)));
    g = gear_geometry(M.z1(k), M.z2(k), M.mn_mm(k), M.beta_deg(k), M.b_mm(k), M.ring(k) == 1, 20);
    r = gbd.calc.efficiency.meshLoss(g, f * M.T1_Nm(k), M.n1_rpm(k), value('eta_oil'), in.Ra_um, in.XL);
    no = sprintf('%d', k);
    % the relation is used inside its range only, so its numbers are those of the range
    [line, v] = gbd.calc.efficiency.meshRange(r.line, r.v_t);
    text = say('2_text', k);
    if line > r.line
        text = strcat(text, {' '}, gbd.calc.shared.say('efficiency_m_mu_line', gbd.calc.shared.short(r.line, line), line));
    end
    if v < r.v_t
        text = strcat(text, {' '}, gbd.calc.shared.say('efficiency_m_mu_v', gbd.calc.shared.short(r.v_t, v), v));
    end
    s(end + 1) = gbd.calc.step(say('2_title'), text, ...
        '0.048 («w_{bt}»/(«v_{sum}» «\rho_{red}»))^0.2 «\eta_{oil}»^(-0.05) «Ra»^0.25 «X_L»', ['mu_' no], none, ...
        'Values', [value3('w_{bt}', line, 'N/mm'); value3('v_{sum}', 2 * v * sin(g.alpha_t), 'm/s'); ...
        value3('\rho_{red}', r.rho_red, 'mm')]);
    s(end + 1) = gbd.calc.step(none, say('2_loss'), ['«N» «P_{m}» «\mu_{mz,' no '}» «H_{V,' no '}»'], ['P_' no], none, 'Values', ...
        [value3('N', M.count(k), '–'); value3('P_{m}', r.P_mesh, 'W')]);

    % ---- the bearing with the largest loss, when it is a rolling bearing of the table
    if height(B) > 0
        [~, k] = max(loss(height(M), height(B)));
        n = abs(B.n_rpm(k));
        b = gbd.calc.efficiency.bearingLoss(B.dm_mm(k), n, value('nu'), hypot(f * B.Ft_N(k), B.F0_N(k)), B.f0(k), B.f1(k));
        V = [value3('f_0', B.f0(k), '–'); value3('d_m', B.dm_mm(k), 'mm'); value3('n_B', n, 'rpm'); value3('f_1', B.f1(k), '–')
            value3('F_B', hypot(f * B.Ft_N(k), B.F0_N(k)), 'N'); value3('N', B.count(k), '–')];
        tpl = '1.6*10^-5 «f_0» «d_m»^3';
        if value('nu') * n >= 2000
            tpl = '10^-7 «f_0» («\nu» «n_B»)^(2/3) «d_m»^3';
        end
        s(end + 1) = gbd.calc.step(say('3_title'), say('3_text', k), tpl, '', none, 'Symbol', 'M_0', 'Unit', 'N·mm', ...
            'Label', say('M0'), 'Values', V);
        s(end + 1) = gbd.calc.step(none, say('3_load'), '«f_1» «F_B» «d_m»', '', none, 'Symbol', 'M_1', 'Unit', 'N·mm', ...
            'Label', say('M1'), 'Values', V);
        if abs(value(sprintf('P_%d', height(M) + k)) - B.count(k) * b.P) <= 1e-9 * max(b.P, 1)
            s(end + 1) = gbd.calc.step(none, say('3_loss'), '«N» («M_0» + «M_1»)/1000 * 2 π «n_B»/60', ...
                sprintf('P_%d', height(M) + k), none, 'Values', V);
        end
    end

    % ---- the gear with the largest windage
    if height(W) > 0
        [~, k] = max(loss(height(M) + height(B), height(W)));
        s(end + 1) = gbd.calc.step(say('4_title'), say('4_text', k), ['«N» * 2.82*10^-4 (1 + 4.6 «b»/«d») «n_D»^2.8 ' ...
            '(«d»/2000)^4.6 (0.028 «\eta_{oil}» + 0.019)^0.2'], sprintf('P_%d', height(M) + height(B) + k), none, 'Values', ...
            [value3('N', W.count(k), '–'); value3('b', W.b_mm(k), 'mm'); value3('d', W.d_mm(k), 'mm')
            value3('n_D', abs(W.n_rpm(k)), 'rpm')]);
    end

    % ---- the sum
    s(end + 1) = gbd.calc.step(say('5_title'), say('5_text'), '«P_{mesh}» + «P_{brg}» + «P_{wind}» + «P_{ext}»', 'P_loss');
    s(end + 1) = gbd.calc.step(none, say('5_eta'), '100 (1 - «P_{loss}»/«P_{in}»)', 'eta');
end

if has('eta') && isfinite(out.headline.value)
    t = say('lead', gbd.calc.shared.short(out.headline.value, 100), gbd.calc.shared.short(value('P_loss') / 1000));
    [~, k] = max([value('P_mesh'), value('P_brg'), value('P_wind')]);
    big = {'mesh', 'brg', 'wind'};
    t = strcat(t, {' '}, say(['lead_' big{k}]));
elseif any(strcmp({out.checks.state}, 'finding'))
    t = say('lead_fail');
else
    t = say('lead_open');
end
Y = gbd.calc.tell('storyefficiency', t, s, {'eps_min', 'eps_min'; 'eps_max', 'eps_max'; 'losses', 'losses'}, {});
end

function V = value3(symbol, x, unit)
% A value of a formula with its label storyefficiency_v_<letters of the symbol>.
V = [{symbol, x, unit}, say(['v_' regexprep(symbol, '[^A-Za-z0-9]', '')])];
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['storyefficiency_' key], varargin{:});
end
