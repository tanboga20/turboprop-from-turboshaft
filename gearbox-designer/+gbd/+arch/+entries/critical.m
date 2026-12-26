function e = critical(id, txt, lead, shafts, prop, in)
%CRITICAL Trace entry of the bending critical speeds of the shafts.
%   e = gbd.arch.entries.critical(id, txt, lead, shafts, prop, in)
%
%   id is the id of the entry and txt the texts the architecture gives: a struct with
%   title_tr, title_en, formula_tex, reference_tr, reference_en, note_tr and note_en.
%   shafts holds the architecture's own shafts, an nx3 cell of a name, the shaft (a
%   gbd.arch.layout.gearShaft or quillShaft output: sh, n, n_cr) and the source text of
%   its speed ({'in', x, 'parametre: n_out_rpm (giriş mili)'}). lead holds the input rows
%   the architecture words (nx4 cell: name, value, unit, source: spans and disc masses),
%   prop is the propeller shaft (gbd.arch.layout.propShaft or a shaft with its fields)
%   and in the sizing inputs.
%   Inputs: E and the steel density, d_o and d_i of each shaft and of the propeller
%   shaft, lead, the propeller mass, span and overhang, the two margin factors and the
%   running speed of each shaft and of the propeller. Outputs, for each shaft and the
%   propeller shaft ('prop'): n_crit and n_lim = ncr_margin n_cont_max n. Checks:
%   n_crit >= n_lim for each; one whose data is missing is not evaluated
%   (gbd.arch.entries.openChecks). While the propeller's centre of gravity is not known, the
%   output a_cg,max gives the farthest it may lie from the flange
%   (gbd.arch.layout.shaftAllowance).
%   The guide (gbd.trace.guide) reads the step: the relations of the shafts with a disc
%   between two simple supports (Dunkerley; only when the architecture gives their spans)
%   and of the overhung propeller with their numbers (for a propeller shaft that carries
%   a gear, prop.gear of gbd.arch.layout.gearPropShaft, the overhung propeller and the
%   gear disc at mid-span combined by Dunkerley's formula, the disc being the row
%   m_d,prop that the architecture gives in lead: error gbd:arch:disc without it; its
%   assumptions then say that its diameter comes from loads summed in the worst
%   direction, an upper bound independent of the plane), the margins with their units and
%   that the propeller's margin is that of the translational mode, and the fixed
%   assumptions: the translational mode on rigid bearings (the forward critical speed
%   lower on flexible bearings), a disc or the propeller as a point mass, the diametral
%   inertia of the propeller left out (its whirl is in the full check,
%   gbd.calc.shaft.propWhirl) and the torsional vibration not checked here. Its part
%   'next' is the architecture's own
%   (txt.guide.next_tr, next_en): which later step, if any, reads a row of this one
%   depends on the architecture. The architecture gives, in txt.guide.spans, the span and
%   the disc of each of its own shafts, a struct array with name (as in shafts), L (the
%   symbol of its span, e.g. 'L_1'), disc (the row of its disc mass, e.g. 'm_d,in') and
%   support, what holds its ends ('bearings', or 'splines' for a floating shaft held by
%   the splines at its ends; without the field no support is named, and any other value is
%   error gbd:arch:support), and in txt.guide.design the relation of each span ({'L_1',
%   'b_1 + ΔL_1', f, 'mm'}, gbd.trace.guideCalc).

shafts = [shafts; {'prop', struct('sh', prop.sh, 'n', in.n_prop, 'n_cr', prop.n_cr), ...
    'parametre: n_prop_rpm'}];
dia = cell(0, 4);
speed = cell(0, 4);
rows = cell(0, 3);
checks = gbd.trace.noChecks();
for j = 1:size(shafts, 1)
    [name, x, src] = shafts{j, :};
    n_lim = in.ncr_margin * in.n_cont_max * x.n;
    dia = [dia; {    %#ok<AGROW>
        ['d_o,' name],  x.sh.d_o,  'mm',  'iz: layout.shafts'
        ['d_i,' name],  x.sh.d_i,  'mm',  'iz: layout.shafts'
        }];
    speed(end + 1, :) = {['n_' name], x.n, 'rpm', src}; %#ok<AGROW>
    rows = [rows; {['n_crit,' name], x.n_cr, 'rpm'; ['n_lim,' name], n_lim, 'rpm'}]; %#ok<AGROW>
    checks = [checks; gbd.trace.check(['n_crit,' name], x.n_cr, '>=', n_lim)]; %#ok<AGROW>
end
rho = 'varsayım: rgb_inputs.rho_steel';
if isfield(in, 'shaft_rho')                  % another metal than steel
    rho = gbd.arch.entries.materialSource(in, 'shaft', rho);
end
inputs = [{
    'E',         in.shaft_E,       'MPa',     gbd.arch.entries.materialSource(in, 'shaft', 'varsayım: rgb_inputs.shaft_E')
    'ρ',         gbd.mat.rho(in, 'shaft'), 'kg/mm³', rho
    }; dia; lead; {
    'm_p',       in.m_prop,        'kg',      'parametre: prop_mass_kg'
    'L_p',       in.prop_span,     'mm',      'parametre: span_prop_mm'
    'a_p',       in.prop_overhang, 'mm',      'parametre: overhang_mm'
    'k_crit',    in.ncr_margin,    '–',       'varsayım: rgb_inputs.ncr_margin'
    'k_cont',    in.n_cont_max,    '–',       'parametre: n_cont_pct'
    }; speed];
checks = gbd.arch.entries.openChecks(checks, in);
noCg = isfield(in, 'origin') && strcmp(in.origin.prop_cg, 'none');
if noCg                                     % how far the propeller's weight may stand off
    rows(end + 1, :) = {'a_cg,max', gbd.arch.layout.shaftAllowance(prop, in).cg_max_mm, 'mm'};
end
V = gbd.trace.guideValues(inputs, rows);
gear = isfield(prop, 'gear');               % a propeller shaft that carries a gear
if gear && ~isKey(V, 'm_d,prop')
    error('gbd:arch:disc', ['A propeller shaft that carries a gear needs the row m_d,prop of its gear ' ...
        'disc among the rows of the arrangement (lead).']);
end
spans = struct('name', {}, 'L', {}, 'disc', {}, 'support', {});
if isfield(txt, 'guide') && isfield(txt.guide, 'spans')
    spans = txt.guide.spans;
end
supports = {};
if isfield(spans, 'support')
    given = {spans.support};
    if ~all(cellfun(@(x) ischar(x) && any(strcmp(x, {'bearings', 'splines'})), given))
        error('gbd:arch:support', ['The support of each span (txt.guide.spans) is ''bearings'' or ' ...
            '''splines''.']);
    end
    supports = unique(given);
end
G = cell(1, 2);
for k = 1:2
    lang = {'tr', 'en'};
    lang = lang{k};
    base = struct('purpose', purpose(V, lang), 'method', {method(~isempty(spans), supports, gear, lang)}, ...
        'design', {design(shafts(:, 1), spans, gear)}, 'meaning', {meaning(V, checks, lang)}, ...
        'next', {cell(1, 0)}, 'assumptions', {assumptions(gear, lang)});
    if noCg
        base.assumptions = [{sprintf(gbd.ui.str('owndata_critical_no_cg', lang), ...
            gbd.ui.fmt(V('a_cg,max').x, lang, 'Significant', 3, 'Round', 'down'))}, base.assumptions];
    end
    G{k} = guideOf(V, txt, base, lang);
end
e = assemble(id, txt, inputs, rows, checks, G{:});
end

% ---------------------------------------------------------------- the guide

function c = purpose(V, lang)
n = @(name) gbd.ui.fmt(V(name).x, lang);
c = sprintf(gbd.ui.byLang(lang, ['Bu adım her milin kritik devrini bulur. Kritik devir, milin titreşiminin hızla ' ...
    'büyüdüğü devirdir. O devirde küçük bir dengesizlik bile büyük bir titreşime dönüşür. Bu yüzden kritik devir ' ...
    'çalışma devrinden yeterince büyük olmalıdır. Sınır, sürekli kullanılan en büyük devrin %%%2$s ' ...
    'üstündedir (k_crit = %3$s). O devir de çalışma devrinin %1$s katıdır (k_cont).'], ['This step finds the ' ...
    'critical speed of each shaft. At the critical speed the vibration of the shaft grows quickly. Even a small ' ...
    'unbalance then turns into a large vibration. The critical speed must therefore be well above the running ' ...
    'speed. The limit is %2$s %% above the largest speed used continuously (k_crit = %3$s). That speed is %1$s ' ...
    'times the running speed (k_cont).']), n('k_cont'), gbd.ui.fmtShort(100 * (V('k_crit').x - 1), lang), n('k_crit'));
end

function c = method(discs, supports, gear, lang)
tr = strcmp(lang, 'tr');
item = @gbd.trace.guideItem;
c = cell(1, 0);
if discs
    % what holds the ends of the shafts, when the architecture says it
    held = struct('bearings', {{'Milin iki ucunu rulmanlar tutar.', 'Bearings hold both ends of the shaft.'}}, ...
        'splines', {{'Yüzer milin iki ucunu kamalar tutar.', 'Splines hold both ends of a floating shaft.'}});
    ends = cellfun(@(k) [' ' held.(k){2 - tr}], supports(isfield(held, supports)), 'UniformOutput', false);
    ends = [ends{:}];
    disc = 'I = π·(d_o⁴ − d_i⁴)/64,  ω_d = √(1000·48·E·I/(L³·m_d))';
    own = 'μ = 1000·ρ·π·(d_o² − d_i²)/4,  ω_s = (1000·π/L)²·√(10⁻⁶·E·I/μ)';
    both = '1/ω_crit² = 1/ω_d² + 1/ω_s²';
    if tr
        c{end + 1} = item(['Dişli taşıyan mil, iki mesnet arasında duran içi boş bir kiriş olarak hesaplanır.' ends ...
            ' Dişli, milin ortasında bir nokta kütle sayılır (disk, m_d). Uygulama önce yalnız dişlinin titreşim ' ...
            'frekansını bulur (ω_d). Sonra milin kendi kütlesinin frekansını bulur (ω_s). Dunkerley formülü ikisini ' ...
            'birleştirir. I eğilme atalet momenti [mm⁴] · L mesnetler arası mesafe [mm] · E elastisite modülü [MPa] ' ...
            '· μ bir metre milin kütlesi [kg/m] · ρ çeliğin yoğunluğu [kg/mm³].'], disc, own, both);
    else
        c{end + 1} = item(['A shaft that carries a gear is calculated as a hollow beam on two supports.' ends ...
            ' The gear counts as a point mass at mid-span (the disc, m_d). The app first finds the natural ' ...
            'frequency of the gear alone (ω_d). Then it finds that of the mass of the shaft alone (ω_s). ' ...
            'Dunkerley''s formula combines the two. I second moment of area [mm⁴] · L distance between the supports ' ...
            '[mm] · E elastic modulus [MPa] · μ mass of one metre of shaft [kg/m] · ρ density of the steel [kg/mm³].'], disc, own, both);
    end
end
if gear
    each = 'ω_p,prop = √(1000·3·E·I_prop/(a_p²·(L_p + a_p)·m_p)),  ω_d,prop = √(1000·48·E·I_prop/(L_p³·m_d,prop))';
    both = '1/ω_crit,prop² = 1/ω_p,prop² + 1/ω_d,prop²';
    if tr
        c{end + 1} = item(['Pervane mili iki rulmana oturan bir kiriştir. Rulmanlar arası mesafe L_p, konsol boyu ' ...
            'a_p. Pervane (m_p) milin ucundadır, çark (m_d,prop) iki rulmanın ortasındadır. İkisi de bir noktada ' ...
            'toplanmış kütle sayılır, milin kendi kütlesi hesaba katılmaz. Pervanenin ve çarkın frekansı ayrı ayrı ' ...
            'bulunur. Dunkerley formülü ikisini birleştirir.'], each, both);
    else
        c{end + 1} = item(['The propeller shaft is a beam on two bearings. L_p is the bearing span, a_p the ' ...
            'overhang. The propeller (m_p) is at the end of the shaft, the gear (m_d,prop) midway between the two ' ...
            'bearings. Both count as masses in one point, and the mass of the shaft itself is left out. The ' ...
            'frequencies of the propeller and of the gear are found one by one. Dunkerley''s formula combines the ' ...
            'two.'], each, both);
    end
else
    alone = 'ω_crit,prop = √(1000·3·E·I_prop/(a_p²·(L_p + a_p)·m_p))';
    if tr
        c{end + 1} = item(['Pervane mili iki rulmana oturan bir kiriştir. Rulmanlar arası mesafe L_p, konsol boyu ' ...
            'a_p. Pervane milin ucundadır ve bir noktada toplanmış kütle sayılır (m_p). Milin kendi kütlesi hesaba ' ...
            'katılmaz.'], alone);
    else
        c{end + 1} = item(['The propeller shaft is a beam on two bearings. L_p is the bearing span, a_p the ' ...
            'overhang. The propeller is at the end of the shaft and counts as a mass in one point (m_p). The mass ' ...
            'of the shaft itself is left out.'], alone);
    end
end
c{end + 1} = item(gbd.ui.byLang(lang, ['Bulunan frekans dakikadaki devre çevrilir (n_crit). Sonuç, çalışma ' ...
    'devrinden hesaplanan sınırdan küçük olmamalıdır (n_lim).'], ['The frequency found is turned into revolutions ' ...
    'per minute (n_crit). The result must not be below the limit that follows from the running speed (n_lim).']), ...
    'n_crit = 60·ω_crit/(2·π) ≥ n_lim = k_crit·k_cont·n');
end

function d = design(names, spans, gear)
% The relations of each shaft with its numbers.
d = cell(1, 0);
label = struct('in', {{'Giriş mili (in).', 'Input shaft (in).'}}, ...
    'mid', {{'Ara mil (mid).', 'Intermediate shaft (mid).'}}, ...
    'prop', {{'Pervane mili (prop).', 'Propeller shaft (prop).'}});
for j = 1:numel(names)
    x = names{j};
    o = ['d_o,' x];  i = ['d_i,' x];  I = ['I_' x];  wc = ['ω_crit,' x];
    lines = {{I, ['π·(' o '⁴ − ' i '⁴)/64'], @(v) pi / 64 * (v(o)^4 - v(i)^4), 'mm⁴'}};
    if strcmp(x, 'prop') && gear              % the overhung propeller and the gear disc
        lines = [lines, { %#ok<AGROW>
            {'ω_p,prop', ['√(1000·3·E·' I '/(a_p²·(L_p + a_p)·m_p))'], ...
             @(v) sqrt(3 * v('E') * v(I) / (v('a_p')^2 * (v('L_p') + v('a_p'))) * 1e3 / v('m_p')), 'rad/s'}, ...
            {'ω_d,prop', ['√(1000·48·E·' I '/(L_p³·m_d,prop))'], ...
             @(v) sqrt(48 * v('E') * v(I) / v('L_p')^3 * 1e3 / v('m_d,prop')), 'rad/s'}, ...
            {wc, '1/√(1/ω_p,prop² + 1/ω_d,prop²)', @(v) 1 / sqrt(1 / v('ω_p,prop')^2 + 1 / v('ω_d,prop')^2), 'rad/s'}}];
    elseif strcmp(x, 'prop')
        lines{end + 1} = {wc, ['√(1000·3·E·' I '/(a_p²·(L_p + a_p)·m_p))'], ...
            @(v) sqrt(3 * v('E') * v(I) / (v('a_p')^2 * (v('L_p') + v('a_p'))) * 1e3 / v('m_p')), 'rad/s'}; %#ok<AGROW>
    else
        k = find(strcmp({spans.name}, x), 1);
        if isempty(k)
            continue
        end
        L = spans(k).L;  m = spans(k).disc;
        wd = ['ω_d,' x];  ws = ['ω_s,' x];  mu = ['μ_' x];
        lines = [lines, { %#ok<AGROW>
            {wd, ['√(1000·48·E·' I '/(' L '³·' m '))'], @(v) sqrt(48 * v('E') * v(I) / v(L)^3 * 1e3 / v(m)), 'rad/s'}, ...
            {mu, ['1000·ρ·π·(' o '² − ' i '²)/4'], @(v) 1000 * v('ρ') * pi / 4 * (v(o)^2 - v(i)^2), 'kg/m'}, ...
            {ws, ['(1000·π/' L ')²·√(10⁻⁶·E·' I '/' mu ')'], ...
             @(v) (1000 * pi / v(L))^2 * sqrt(1e-6 * v('E') * v(I) / v(mu)), 'rad/s'}, ...
            {wc, ['1/√(1/' wd '² + 1/' ws '²)'], @(v) 1 / sqrt(1 / v(wd)^2 + 1 / v(ws)^2), 'rad/s'}}];
    end
    lines = [lines, { %#ok<AGROW>
        {['n_crit,' x], ['60·' wc '/(2·π)'], @(v) 60 * v(wc) / (2 * pi)}, ...
        {['n_lim,' x], ['k_crit·k_cont·n_' x], @(v) v('k_crit') * v('k_cont') * v(['n_' x])}}];
    head = {[x '.'], [x '.']};
    if isfield(label, x)
        head = label.(x);
    end
    d{end + 1} = [head, lines]; %#ok<AGROW>
end
end

function c = meaning(V, checks, lang)
[c, k, margin] = gbd.trace.guideChecks(checks, lang, {}, 'Units', V);
if k > 0
    q = checks(k).quantity;
    x = q(numel('n_crit,') + 1:end);
    pct = gbd.ui.fmt(100 * margin, lang, 'Significant', 2);
    ratio = '';
    if isKey(V, ['n_' x])
        ratio = sprintf(gbd.ui.byLang(lang, ' Bu kritik devir, çalışma devrinin %s katıdır.', ...
            ' This critical speed is %s times the running speed.'), gbd.ui.fmtShort(V(q).x / V(['n_' x]).x, lang));
    end
    lighter = gbd.ui.byLang(lang, ['Rulmanlar arasındaki daha kısa bir mesafe ve daha hafif bir dişli de onu ' ...
        'yükseltir.'], 'A shorter distance between the bearings and a lighter gear raise it too.');
    if strcmp(x, 'prop')                    % the mass that counts there is the propeller's
        lighter = gbd.ui.byLang(lang, ['Rulmanlar arasındaki daha kısa bir mesafe, daha kısa bir konsol ve daha ' ...
            'hafif bir pervane de onu yükseltir.'], ['A shorter distance between the bearings, a shorter overhang ' ...
            'and a lighter propeller raise it too.']);
    end
    c{end + 1} = [sprintf(gbd.ui.byLang(lang, ['Sınırına en yakın kontrol %s (pay %%%s).%s Mil kalınlaştıkça ' ...
        'rijitliği çapın dördüncü kuvvetiyle büyür ve kritik devir yükselir. '], ['The check closest to its limit ' ...
        'is %s (margin %s %%).%s The stiffness of a shaft grows with the fourth power of its diameter. A thicker ' ...
        'shaft therefore has a higher critical speed. ']), q, pct, ratio) lighter];
end
if isKey(V, 'n_crit,prop')
    c{end + 1} = gbd.ui.byLang(lang, ['Kritik devir n_crit,prop pervanenin yalnız yana gidip gelmesini hesaba katar. Pervane ' ...
        'aynı anda yalpalar da. Bu, onun atalet momentine bağlıdır. Yalpalama pervane milinde iki yörünge dönmesi ' ...
        'doğurur. Mille aynı yönde olanı (forward whirl) genellikle n_crit,prop değerinin üstünde kalır. Ters yönde ' ...
        'olanı (backward whirl) onun çok altına inebilir. İkisini de “Tam denetim” sayfası hesaplar.'], ['The critical ' ...
        'speed n_crit,prop counts only the sideways movement of the propeller. The propeller also tilts at the same time. This ' ...
        'depends on its moment of inertia. The tilting gives the propeller shaft two whirl modes. The one in the ' ...
        'direction of the shaft (forward whirl) usually stays above n_crit,prop. The one against it (backward ' ...
        'whirl) can fall far below it. The page “Full check” calculates both.']);
end
end

function c = assumptions(gear, lang)
c = {
    gbd.ui.byLang(lang, ['Rulmanlar ve gövde tam rijit alınır. Gerçekte biraz esnerler, bu yüzden gerçek kritik ' ...
        'devir daha düşüktür.'], ['The bearings and the housing are taken as fully rigid. In reality they give a ' ...
        'little, so the real critical speed is lower.'])
    gbd.ui.byLang(lang, ['Bu adım pervanenin atalet momentini ve jiroskopik etkiyi hesaba katmaz. Pervane milinin ' ...
        'yörünge dönmesini (whirl) “Tam denetim” sayfası hesaplar.'], ['This step leaves out the moment of inertia ' ...
        'of the propeller and the gyroscopic effect. The page “Full check” calculates the whirl of the propeller ' ...
        'shaft.'])
    gbd.ui.byLang(lang, ['Destekler her yönde eşit rijit alınır. Eşit değillerse bir dengesizlik ters yönlü ' ...
        'yörünge dönmesini de doğurabilir. Burulma titreşimini bu adım değil, “Burulma dinamiği” sayfası ' ...
        'hesaplar.'], ['The supports are taken as equally stiff in every direction. If they are not, an unbalance ' ...
        'can also excite the backward whirl. The torsional vibration is not calculated in this step ' ...
        'but on the page “Torsional dynamics”.'])};
c = reshape(c, 1, []);
if gear
    c{end + 1} = gbd.ui.byLang(lang, ['Pervane milinin çapı, milleri hesaplayan adımdan gelir (layout.shafts). ' ...
        'Orada pervanenin ve çarkın yükleri büyüklükleriyle toplanır, bu yönden bağımsız bir üst sınırdır. Kritik ' ...
        'devir yüklerin yönüne bağlı değildir.'], ['The diameter of the propeller shaft comes from the step of the ' ...
        'shafts (layout.shafts). There the loads of the propeller and of the gear are added by size. This upper ' ...
        'bound does not depend on the direction, and neither does the critical speed.']);
end
end
