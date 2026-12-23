function out = compute(in)
%COMPUTE The oil film between the teeth of a gear mesh and its risk of scuffing.
%   out = gbd.calc.film.compute(in) follows the calculator contract (gbd.calc.validateOut) for
%   the inputs in of gbd.calc.film.spec.
%
%   Two calculations judge the scuffing, both also used by the page of the temperatures
%   (gbd.calc.film.judge):
%     index    the scoring index of AGMA 217.01 (gbd.calc.film.index), with the constant
%              friction and the limits that belong to it
%     energy   the friction energy a flank takes up in one pass (gbd.calc.film.energy), against
%              that at which gears scuffed in tests from 8 to 100 m/s
%   The film is that of Dowson and Higginson (gbd.calc.film.lambda).
%   Checks:
%     index     the index at most Tindex_C. Its warning names the changes that bring it there
%               (gbd.calc.film.changes)
%     energy    the energy at most the lowest one that made the test gears scuff at this speed.
%               Not evaluated above the highest speed tested
%     lambda    the film over the roughness at least lambda_min; only when the user gives it:
%               there is no common limit, most aircraft gears of the survey ran below 1
%               The film ratio is the row lambda in any case
%   An index above 136 °C that passes carries a note: a medium or, with a higher limit of the
%   user, a high risk.
%   The headline is the index [°C]. Every text comes from data/strings/film.csv.

S = gbd.calc.film.spec();
label = struct();
for d = S.inputs
    label.(d.id) = {d.label_tr, d.label_en};
end
[warnings, bad] = gbd.calc.shared.checkInputs(in, S);
if ~any(ismember({'pair_type', 'z1', 'z2'}, bad)) && strcmp(char(in.pair_type), 'internal') && in.z2 <= in.z1
    warnings(end + 1) = gbd.calc.warn('film_ring', 'z2', 'warning', say('film_ring_msg', in.z2, in.z1), ...
        say('film_ring_action', label.z2, in.z1 + 1));
    bad{end + 1} = 'z2';
end
ID = {'index', 'energy'};
UNIT = struct('index', '°C', 'energy', 'mJ/mm²', 'lambda', '–');
wanted = ~any(strcmp(bad, 'lambda_min')) && ~isempty(in.lambda_min);
if wanted || any(strcmp(bad, 'lambda_min'))
    ID{end + 1} = 'lambda';
end

c = struct('ok', false);
if isempty(setdiff(bad, 'lambda_min'))
    m = gbd.calc.film.meshOf(in);
    c = gbd.calc.film.path(m);
    if ~c.ok
        warnings(end + 1) = gbd.calc.warn('film_path', 'da1_mm', 'warning', say('film_path_msg'), ...
            say('film_path_action', label.da1_mm, label.da2_mm));
    end
end
rows = gbd.calc.row();
checks = gbd.calc.check();
if ~c.ok
    why = say('film_reason_path');
    if ~isempty(setdiff(bad, 'lambda_min'))
        why = say('film_reason_inputs', names(setdiff(bad, 'lambda_min', 'stable'), label));
    end
    for id = ID
        checks(end + 1) = gbd.calc.check(id{1}, say(['film_check_' id{1}]), 'not_evaluated', NaN, NaN, UNIT.(id{1}), why); %#ok<AGROW>
    end
    t = say('film_summary_none', why);
    out = struct('headline', gbd.calc.shared.headline(say('film_headline'), NaN, '°C', checks), 'summary_tr', t{1}, ...
        'summary_en', t{2}, 'rows', rows, 'checks', checks, 'warnings', warnings, 'figures', {{}}, 'zero_load', false);
    return
end

oil = gbd.calc.shared.oil(char(in.film_oil), in.Tb_C);
ix = gbd.calc.film.index(m, in.Tb_C, c);
en = gbd.calc.film.energy(m, in.Tb_C, char(in.film_oil), c);
fi = gbd.calc.film.lambda(m, in.Tb_C, char(in.film_oil), c);
v = gbd.calc.film.judge(ix, en, c.v, in.Tindex_C);
ch = gbd.calc.film.changes(m, in.Tb_C, in.Tindex_C);
q = rmfield(m, 'Ra');                       % the true rise, with the friction of an oil film
fl = gbd.therm.flash(q, in.T1_Nm, in.n1_rpm, in.Ra_um, oil.eta);

% ---------------------------------------------------------------- rows
LYN = 'Lynwander, Gear Technology 05-06/1985';
VOR = 'Vorgerd, Tenberge, Joop, Forsch. Ingenieurwes. 86 (2022)';
addRow('v', 'v', c.v, 'm/s', say('film_m_v'), 'v = π d n/60');
addRow('w', 'w', c.w(ix.k), 'N/mm', say('film_m_w', short(100 * c.X(ix.k)), short(c.be)), LYN);
addRow('rough', 'k_S', ix.rough, '–', say('film_m_rough'), LYN);
addRow('Z', 'Z_t', ix.Z, 'mm^{1/4}', say('film_m_Z', short(100 * c.s(ix.k))), LYN);
addRow('dT', '\Delta T', ix.dT, 'K', say('film_m_dT'), LYN);
addRow('index', 'T_f', ix.T, '°C', say('film_m_index', word(['class_' v.class])), LYN);
addRow('risk', 'p', 100 * ix.risk, '%', say('film_m_risk'), LYN);
addRow('mu', '\mu_m', en.mu, '–', say('film_m_mu', short(ix.mu)), 'gbd.calc.efficiency.meshLoss');
addRow('flash', 'T_{fl}', fl.T_film, 'K', say('film_m_flash'), 'Errichello, Gear Technology 05-06/1991');
addRow('energy', 'e_R', en.E, 'mJ/mm²', say('film_m_energy', short(100 * c.s(en.k))), VOR);
addRow('energy_limit', 'e_{lim}', en.limit, 'mJ/mm²', say('film_m_energy_limit', in.Tb_C), VOR);
addRow('eta', '\eta', fi.eta, 'mPa·s', say('film_m_eta', in.Tb_C), 'ASTM D341');
addRow('alpha', '\alpha_p', fi.alpha, '1/GPa', say('film_m_alpha'), LYN);
addRow('h', 'h_{min}', fi.h, 'µm', say('film_m_h'), LYN);
addRow('sigma', '\sigma', fi.sigma, 'µm', say('film_m_sigma'), LYN);
addRow('lambda', '\lambda', fi.lam, '–', say(['film_m_lam_' regime(fi.lam)]), LYN);
stiff = gbd.calc.shared.meshStiffness(c.G, c.Ft / m.b);
addRow('relief', 'C_a', c.Ft / cos(c.G.alpha_wt) / m.b / stiff.c_ga, 'µm', say('film_m_relief'), 'ISO 6336-1:2019, (82)-(94)');
for k = 1:numel(ch)
    addRow(['if_' ch(k).id], sprintf('T_{f,%d}', k), ch(k).T, '°C', say(['film_m_if_' ch(k).id], valueOf(ch(k))), LYN);
end

% ---------------------------------------------------------------- checks and warnings
for id = ID
    name = say(['film_check_' id{1}]);
    switch id{1}
        case 'index'
            t = say(['film_scoring_' v.scoring], word(['class_' v.class]), up(ix.T), in.Tindex_C, short(100 * ix.risk));
            checks(end + 1) = gbd.calc.check('index', name, v.scoring, ix.T, in.Tindex_C, '°C', t); %#ok<AGROW>
        case 'energy'
            t = say(['film_energy_' v.energy], up(en.E), short(en.limit), short(c.v));
            if strcmp(v.energy, 'not_evaluated')
                t = say('film_energy_fast', up(en.E), short(c.v), en.hi);
            end
            checks(end + 1) = gbd.calc.check('energy', name, v.energy, en.E, en.limit, 'mJ/mm²', t); %#ok<AGROW>
        case 'lambda'
            limit = NaN;
            if wanted
                limit = in.lambda_min;
            end
            checks(end + 1) = gbd.calc.shared.limitCheck('lambda', name, fi.lam, limit, '–', 'min', ...
                say('film_reason_inputs', label.lambda_min)); %#ok<AGROW>
    end
end
if strcmp(v.scoring, 'finding')
    key = 'film_high_msg';
    if strcmp(v.state, 'unsure')
        key = 'film_unsure_msg';            % the second calculation sees no danger
    end
    [t, id] = gbd.calc.film.advice(ch, label);
    FIELD = struct('relief', 'tip_relief', 'finish', 'Ra_um', 'module', 'mn_mm', 'width', 'b_mm', 'oil', 'Tb_C', ...
        'together', 'Ra_um', 'none', 'mn_mm');
    field = FIELD.(id);
    warnings(end + 1) = gbd.calc.warn('film_scoring', field, 'warning', say(key, up(ix.T), in.Tindex_C), t);
elseif ~strcmp(v.class, 'low')
    [t, field] = mild(ch, m, label);
    warnings(end + 1) = gbd.calc.warn('film_medium', field, 'info', say('film_medium_msg', word(['class_' v.class]), short(ix.T), short(100 * ix.risk)), t);
end
if strcmp(v.energy, 'finding')
    field = 'Ra_um';
    t = say('film_energy_action', label.Ra_um);
    if ~m.relief
        field = 'tip_relief';
        t = say('film_energy_relief', label.tip_relief);
    end
    warnings(end + 1) = gbd.calc.warn('film_energy', field, 'warning', ...
        say('film_energy_msg', up(en.E), short(en.limit)), t);
end
if wanted && strcmp(checks(end).state, 'finding')
    need = m.Ra * fi.lam / in.lambda_min;
    t = say('film_lambda_action', label.Ra_um, short(floor(100 * need) / 100));
    field = 'Ra_um';
    if need < 0.05
        field = 'Tb_C';
        t = say('film_lambda_oil', label.Tb_C, label.lambda_min);
    end
    warnings(end + 1) = gbd.calc.warn('film_lambda', field, 'warning', say('film_lambda_msg', short(fi.lam), in.lambda_min), t);
end

% ---------------------------------------------------------------- summary and drawings
t = say(['film_summary_' v.state], short(ix.T), word(['class_' v.class]));
t = strcat(t, {' '}, say(['film_summary_film_' regime(fi.lam)], short(fi.h), short(fi.lam)));
if ~wanted
    t = strcat(t, {' '}, say('film_summary_no_limit', label.lambda_min));
end
figures = {@(ax, lang) drawRise(ax, lang, c, ix, in.Tb_C, in.Tindex_C), ...
    @(ax, lang) drawChanges(ax, lang, ix, ch, in.Tindex_C), ...
    @(ax, lang) drawTests(ax, lang, c.v, en), ...
    @(ax, lang) drawFilm(ax, lang, c, fi)};
out = struct('headline', gbd.calc.shared.headline(say('film_headline'), ix.T, '°C', checks, {'max', in.Tindex_C}), ...
    'summary_tr', t{1}, 'summary_en', t{2}, 'rows', rows, 'checks', checks, 'warnings', warnings, ...
    'figures', {figures}, 'zero_load', false);

    function addRow(id, symbol, value, unit, method, source)
        if isfinite(value)
            rows(end + 1) = gbd.calc.row(id, say(['film_row_' id]), symbol, value, unit, method, source);
        end
    end
end

function [t, field] = mild(ch, m, label)
% The advice for a medium risk: smoother flanks, and a look at the teeth after the first run.
field = 'Ra_um';
t = say('film_medium_action');
if m.Ra > 0.2
    k = strcmp({ch.id}, 'finish');
    t = strcat(t, {' '}, say('film_medium_finish', label.Ra_um, near(ch(k).T)));
end
end

function t = valueOf(c)
% What a change changes to, for its sentence.
t = {'', ''};
if ~isnan(c.value)
    t = gbd.calc.shared.short(c.value);
end
end

function r = regime(lam)
% The name of the film: full from 4, mixed from 1, boundary below.
r = 'boundary';
if lam >= 4
    r = 'full';
elseif lam >= 1
    r = 'mixed';
end
end

function t = word(key)
t = say(['film_' key]);
end

function t = names(ids, label)
% The names of inputs in both languages, one after the other.
ids = unique(ids, 'stable');
t = {strjoin(cellfun(@(id) label.(id){1}, ids, 'UniformOutput', false), ', '), ...
    strjoin(cellfun(@(id) label.(id){2}, ids, 'UniformOutput', false), ', ')};
end

function t = short(x)
t = gbd.calc.shared.short(x);
end

function t = near(x)
t = {gbd.ui.fmt(round(x), 'tr'), gbd.ui.fmt(round(x), 'en')};
end

function t = up(x)
t = {gbd.ui.fmt(x, 'tr', 'Significant', 3, 'Round', 'up'), gbd.ui.fmt(x, 'en', 'Significant', 3, 'Round', 'up')};
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
