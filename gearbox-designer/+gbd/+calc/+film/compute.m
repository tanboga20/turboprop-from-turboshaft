function out = compute(in)
%COMPUTE The oil film between the teeth of a gear mesh, and what the flanks suffer without one.
%   out = gbd.calc.film.compute(in) follows the calculator contract (gbd.calc.validateOut) for
%   the inputs in of gbd.calc.film.spec.
%
%   The scuffing is judged by the temperature between the teeth: that of the teeth plus the flash
%   temperature of the contact (gbd.therm.flash) against the scuffing temperature of the oil
%   (gbd.therm.scuff). The pages of the temperatures and of the special cases do the same. It is
%   the method that tells the gears that scuffed from those that ran sound (gbd.therm.provenGears).
%   The scoring index of AGMA 217.01 (gbd.calc.film.index) stands beside it as a row for
%   comparison and is not judged. The film is that of Dowson and Higginson (gbd.calc.film.lambda).
%   Two more damages of the flanks follow the ISO documents: the fracture below the hardened
%   layer (gbd.calc.film.fracture) and the micropitting (gbd.calc.film.micropitting), whose film
%   is another one, that its limit belongs to.
%   Checks:
%     contact   the temperature between the teeth with the best estimate of the tooth temperature
%               at most the mean scuffing temperature, and with the worst one at most the lower
%               end of its spread. Its warning names the changes that bring it there
%               (gbd.calc.film.changes)
%     flank_fracture, micropitting   the exposure of the steel at most 0.8, the film at least
%               that of the oil's class (private/flankChecks). A planet with its ring has
%               flank_fracture_ring and micropitting_ring instead, never evaluated: the
%               documents are for external gears
%     lambda    the film over the roughness at least lambda_min; only when the user gives it:
%               there is no common limit, most aircraft gears of the survey ran below 1
%               The film ratio is the row lambda in any case
%   The headline is the best estimate of the temperature between the teeth [°C]; its state leaves
%   out the two checks of a ring, which no change of an input could evaluate. Every text comes
%   from data/strings/film.csv.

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
ID = {'contact', 'flank_fracture', 'micropitting'};
UNIT = struct('contact', '°C', 'flank_fracture', '–', 'micropitting', '–', 'lambda', '–');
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
unsure = {};                                % checks that only the worst estimate fails (gbd.audit.result)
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

T_S = in.Tscuff_C;
if isempty(T_S)
    T_S = gbd.therm.oilLimits(char(in.film_oil)).T_scuff;
end
teeth = [in.Tteeth_C, max([in.Tteeth_C, in.Tteeth_max_C])];
oil = gbd.calc.shared.oil(char(in.film_oil), in.Tb_C);
fl = gbd.therm.flash(m, in.T1_Nm, in.n1_rpm, in.Ra_um, oil.eta);
q = gbd.therm.scuff(fl.T, teeth, T_S);
ix = gbd.calc.film.index(m, in.Tb_C, c);
fi = gbd.calc.film.lambda(m, in.Tb_C, char(in.film_oil), c);
ch = gbd.calc.film.changes(m, char(in.film_oil), in.Tb_C, teeth, T_S);
iso = flankChecks(in, m, c, label);

% ---------------------------------------------------------------- rows
LYN = 'Lynwander, Gear Technology 05-06/1985';
BLOK = 'Errichello, Gear Technology 05-06/1991; ISO/TS 6336-20:2022';
WINK = 'Wink, Gear Technology 11-12/2012';
addRow('v', 'v', c.v, 'm/s', say('film_m_v'), 'v = π d n/60');
addRow('w', 'w', fl.w, 'N/mm', say('film_m_w'), BLOK);
addRow('slide', 'v_g', fl.v_slide, 'm/s', say('film_m_slide'), BLOK);
addRow('mu', '\mu_m', fl.mu, '–', say('film_m_mu'), 'ISO/TS 6336-20:2022, (23)');
addRow('flash', 'T_{fl}', fl.T, 'K', say('film_m_flash', short(100 * fl.at)), BLOK);
addRow('contact', 'T_B', q.contact(1), '°C', say('film_m_contact', short(teeth(1)), gbd.calc.shared.percent(q.risk(1))), WINK);
if teeth(2) > teeth(1)
    addRow('contact_max', 'T_{B,max}', q.contact(2), '°C', say('film_m_contact_max', short(teeth(2)), gbd.calc.shared.percent(q.risk(2))), WINK);
end
addRow('scuff', 'T_S', q.mean, '°C', say('film_m_scuff'), 'Errichello, Gear Technology 05-06/1991');
addRow('scuff_low', 'T_{S,10}', q.low, '°C', say('film_m_scuff_low'), WINK);
addRow('index', 'T_f', ix.T, '°C', say('film_m_index', short(100 * ix.risk)), LYN);
addRow('eta', '\eta', fi.eta, 'mPa·s', say('film_m_eta', in.Tb_C), 'ASTM D341');
addRow('alpha', '\alpha_p', fi.alpha, '1/GPa', say('film_m_alpha'), LYN);
addRow('h', 'h_{min}', fi.h, 'µm', say('film_m_h'), LYN);
addRow('sigma', '\sigma', fi.sigma, 'µm', say('film_m_sigma'), LYN);
addRow('lambda', '\lambda', fi.lam, '–', say(['film_m_lam_' regime(fi.lam)]), LYN);
rows = [rows, iso.rows];
stiff = gbd.calc.shared.meshStiffness(c.G, c.Ft / m.b);
addRow('relief', 'C_a', c.Ft / cos(c.G.alpha_wt) / m.b / stiff.c_ga, 'µm', say('film_m_relief'), 'ISO 6336-1:2019, (82)-(94)');
for k = 1:numel(ch)
    addRow(['if_' ch(k).id], sprintf('T_{B,%d}', k), ch(k).T, '°C', say(['film_m_if_' ch(k).id], valueOf(ch(k))), BLOK);
end

% ---------------------------------------------------------------- checks and warnings
for id = ID
    name = say(['film_check_' id{1}]);
    switch id{1}
        case 'contact'
            t = say(['film_contact_' q.state], up(q.value), down(q.limit), gbd.calc.shared.percent(q.risk(1)));
            state = q.state;
            if strcmp(state, 'unsure')
                state = 'finding';
                unsure = {'contact'};
            end
            checks(end + 1) = gbd.calc.check('contact', name, state, q.value, q.limit, '°C', t); %#ok<AGROW>
        case {'flank_fracture', 'micropitting'}
            checks(end + 1) = iso.checks(startsWith({iso.checks.id}, id{1})); %#ok<AGROW>
        case 'lambda'
            limit = NaN;
            if wanted
                limit = in.lambda_min;
            end
            checks(end + 1) = gbd.calc.shared.limitCheck('lambda', name, fi.lam, limit, '–', 'min', ...
                say('film_reason_inputs', label.lambda_min)); %#ok<AGROW>
    end
end
if any(strcmp(q.state, {'finding', 'unsure'}))
    [t, id] = gbd.calc.film.advice(ch, label, teeth(2), q.low, fl.T);
    FIELD = struct('relief', 'tip_relief', 'finish', 'Ra_um', 'module', 'mn_mm', 'width', 'b_mm', 'oil', 'Tb_C', ...
        'together', 'Ra_um', 'ep', 'film_oil', 'all', 'film_oil', 'none', 'mn_mm', 'teeth', 'Tteeth_max_C');
    warnings(end + 1) = gbd.calc.warn('film_scuffing', FIELD.(id), 'warning', ...
        say(['film_contact_' q.state], up(q.value), down(q.limit), gbd.calc.shared.percent(q.risk(1))), t);
end
warnings = [warnings, iso.warnings];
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
t = say(['film_summary_' q.state], near(q.contact(1)), near(q.contact(2)));
t = strcat(t, {' '}, say(['film_summary_film_' regime(fi.lam)], short(fi.h), short(fi.lam)));
if ~wanted
    t = strcat(t, {' '}, say('film_summary_no_limit', label.lambda_min));
end
for k = find(ismember({checks.id}, {'flank_fracture', 'micropitting'}) & strcmp({checks.state}, 'not_evaluated'))
    t = strcat(t, {' '}, say('film_summary_open', {checks(k).label_tr, checks(k).label_en}, ...
        {checks(k).reason_tr, checks(k).reason_en}));
end
figures = {@(ax, lang) drawRise(ax, lang, c, fl, teeth, q), ...
    @(ax, lang) drawChanges(ax, lang, q, ch), ...
    @(ax, lang) drawProven(ax, lang, q), ...
    @(ax, lang) drawFilm(ax, lang, c, fi)};
figures = [figures, iso.figures];
judged = checks(~endsWith({checks.id}, '_ring'));
out = struct('headline', gbd.calc.shared.headline(say('film_headline'), q.contact(1), '°C', judged, {'max', q.mean}), ...
    'summary_tr', t{1}, 'summary_en', t{2}, 'rows', rows, 'checks', checks, 'warnings', warnings, ...
    'figures', {figures}, 'zero_load', false);
out.unsure = unsure;

    function addRow(id, symbol, value, unit, method, source)
        if isfinite(value)
            rows(end + 1) = gbd.calc.row(id, say(['film_row_' id]), symbol, value, unit, method, source);
        end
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

function t = down(x)
t = {gbd.ui.fmt(floor(x), 'tr'), gbd.ui.fmt(floor(x), 'en')};
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
