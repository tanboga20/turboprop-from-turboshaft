function Y = story(in, out)
%STORY What the noise calculation does, step by step, for its report.
%   Y = gbd.calc.noise.story(in, out) for the inputs in and their result out
%   (gbd.calc.noise.compute), with the fields of gbd.calc.tell. The steps follow the mesh that is
%   heard most; the table of results has every mesh. The texts: data/strings/storynoise.csv.

none = {'', ''};
ids = {out.rows.id};
value = @(id) out.rows(strcmp(ids, id)).value;
s = gbd.calc.step();
known = any(strcmp(ids, 'I_c'));
if known
    share = in.nz_share / 100;
    fit = 1 + (share - 1) * strcmp(in.nz_relief, 'cruise');
    K = nnz(startsWith(ids, 'q_'));
    [~, k] = max(arrayfun(@(j) value(sprintf('q_%d', j)), 1:K));
    n = sprintf('%d', k);
    t = in.nz_mesh(in.nz_mesh.count > 0, :);
    M = struct('g', cell(1, K), 'T1', [], 'n1', [], 'count', [], 'z_c', [], 'C_a', NaN, 'L', NaN);
    for j = 1:K
        M(j).g = gear_geometry(t.z1(j), t.z2(j), t.mn_mm(j), t.beta_deg(j), t.b_mm(j), t.ring(j) == 1, 20);
        [M(j).T1, M(j).n1, M(j).count, M(j).z_c] = deal(t.T1_Nm(j), t.n1_rpm(j), t.count(j), t.z_c(j));
        M(j).C_a = value(sprintf('Ca_%d', j));
    end
    [~, D] = gbd.calc.noise.index(M, share, fit);
    d = D(k);
    g = M(k).g;
    S = 10.^([D.level] / 10);
    together = sqrt(M(k).count);                    % two independent paths, or all planets
    if M(k).z_c > 0
        together = M(k).count;
    end

    s(end + 1) = gbd.calc.step(say('1_title'), say('1_text', k), '«z_1» «n_1»/60', ['f_' n], none, 'Values', ...
        [value3('z_1', g.z1, '–'); value3('n_1', M(k).n1, 'rpm')]);
    s(end + 1) = gbd.calc.step(say('2_title'), say('2_text'), '((1.11 + «\epsilon_\alpha»/2)^2/2 - 1.17)^(-0.5)', '', ...
        say('2_source'), 'Symbol', 'b_0', 'Unit', '–', 'Label', say('b0'), 'Values', value3('\epsilon_\alpha', g.eps_alpha, '–'));
    s(end + 1) = gbd.calc.step(none, say('2_error'));
    s(end + 1) = gbd.calc.step(say('3_title'), say('3_text'), ['«c_{\gamma}» «b» «e_{' n '}»'], ['F_' n], none, 'Values', ...
        [value3('c_{\gamma}', d.c, 'N/(mm·µm)'); value3('b', g.b, 'mm')]);
    s(end + 1) = gbd.calc.step(say('4_title'), say('4_text'), ['9.8 log10(«N» «F_{' n '}») + 37.8 log10(min(max(«f_{' n ...
        '}», 348), 3060)/1000) - «R_{' n '}»'], '', say('4_source'), 'Symbol', 'L_1', 'Unit', 'dB', 'Label', say('L1'), ...
        'Values', value3('N', together, '–'));
    s(end + 1) = gbd.calc.step(none, say('4_sum'), '10 log10(«Z») - «I_0»', 'I_c', none, 'Values', ...
        [value3('Z', sum(S), '–'); value3('I_0', 10 * log10(sum(S)) - value('I_c'), 'dB')]);
end
if any(strcmp(ids, 'L_general'))
    s(end + 1) = gbd.calc.step(say('5_title'), say('5_text'), '10 log10(10^-8 * 1000 «P»/10^-12)', 'L_ratio_lo');
    s(end + 1) = gbd.calc.step(none, say('5_general'), ['78 + 3 log10(«n_{p}») + 4 log10(«P_{hp}») ' ...
        '+ 10 log10(7 + 10^-0.3 + 10^-0.6) + 8'], 'L_general', none, 'Values', value3('P_{hp}', in.nz_P_kW / 0.74569987, 'hp'));
    s(end + 1) = gbd.calc.step(none, say('5_trend'), '107.7 + 17.4 log10(«P_{hp}»/1890)', 'L_trend', none, 'Values', ...
        value3('P_{hp}', in.nz_P_kW / 0.74569987, 'hp'));
    s(end + 1) = gbd.calc.step(none, say('5_range'));
end

if known
    t = say('lead', gbd.calc.shared.short(value('I_c')), value('L_lo'), value('L_hi'));
elseif any(strcmp({out.checks.state}, 'finding'))
    t = say('lead_fail');
else
    t = say('lead_open');
end
meaning = {'eps', 'eps'; 'contact', 'contact'; 'level', 'level'};
meaning = meaning(ismember(meaning(:, 1), {out.checks.id}), :);
unused = {};
if ~strcmp(in.nz_relief, 'own')
    unused = {'nz_Ca_um'};
end
Y = gbd.calc.tell('storynoise', t, s, meaning, unused);
end

function V = value3(symbol, x, unit)
% A value of a formula with its label storynoise_v_<letters of the symbol>.
V = [{symbol, x, unit}, say(['v_' regexprep(symbol, '[^A-Za-z0-9]', '')])];
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['storynoise_' key], varargin{:});
end
