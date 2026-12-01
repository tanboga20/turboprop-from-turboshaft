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
%   and in the legacy-form inputs.
%   Inputs: E and the steel density, d_o and d_i of each shaft and of the propeller
%   shaft, lead, the propeller mass, span and overhang, the two margin factors and the
%   running speed of each shaft and of the propeller. Outputs, for each shaft and the
%   propeller shaft ('prop'): n_crit and n_lim = ncr_margin n_cont_max n. Checks:
%   n_crit >= n_lim for each.
%   The guide (gbd.trace.guide) reads the step: the relations of the shafts with a disc
%   between two simple supports (Dunkerley; only when the architecture gives their spans)
%   and of the overhung propeller with their numbers, the margins with their units and
%   that the propeller's margin is that of the translational mode, and the fixed
%   assumptions: the translational mode on rigid bearings (the forward critical speed
%   lower on flexible bearings), a disc or the propeller as a point mass, the diametral
%   inertia of the propeller left out (no gyroscopic effect, no whirl model; with it the
%   first mode can fall to about half n_crit,prop), the backward whirl of DYN-05 and the
%   torsional vibration of DYN-02 not checked. Its part 'next' is the architecture's own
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
inputs = [{
    'E',         in.shaft_E,       'MPa',     'varsayım: rgb_inputs.shaft_E'
    'ρ',         in.rho_steel,     'kg/mm³',  'varsayım: rgb_inputs.rho_steel'
    }; dia; lead; {
    'm_p',       in.m_prop,        'kg',      'parametre: prop_mass_kg'
    'L_p',       in.prop_span,     'mm',      'varsayım: rgb_inputs.prop_span'
    'a_p',       in.prop_overhang, 'mm',      'varsayım: rgb_inputs.prop_overhang'
    'k_crit',    in.ncr_margin,    '–',       'varsayım: rgb_inputs.ncr_margin (DYN-01)'
    'k_cont',    in.n_cont_max,    '–',       'varsayım: rgb_inputs.n_cont_max (DYN-01)'
    }; speed];
V = gbd.trace.guideValues(inputs, rows);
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
    base = struct('purpose', purpose(V, lang), 'method', {method(~isempty(spans), supports, lang)}, ...
        'design', {design(shafts(:, 1), spans)}, 'meaning', {meaning(V, checks, lang)}, ...
        'next', {cell(1, 0)}, 'assumptions', {assumptions(lang)});
    G{k} = guideOf(V, txt, base, lang);
end
e = assemble(id, txt, inputs, rows, checks, G{:});
end

% ---------------------------------------------------------------- the guide

function c = purpose(V, lang)
n = @(name) gbd.ui.fmt(V(name).x, lang);
c = sprintf(gbd.ui.byLang(lang, ['Bu adım millerin ilk eğilme kritik hızını bulur. Kritik hızda milin dönme ' ...
    'frekansı eğilme doğal frekansına eşittir ve küçük bir dengesizlik büyük bir titreşime dönüşür. Her ' ...
    'milin kritik hızı, çalışma hızının k_crit·k_cont = %s·%s katından büyük olmalıdır: sürekli hız ' ...
    'aralığının üstünün %%20 üzerinde (DYN-01).'], ['This step finds the first bending critical speed ' ...
    'of each shaft. At the critical speed the running frequency of the shaft equals its bending natural ' ...
    'frequency, and a small unbalance turns into a large vibration. The critical speed of each shaft ' ...
    'must be above k_crit·k_cont = %s·%s times its running speed: 20 %% above the top of the ' ...
    'continuous speed range (DYN-01).']), n('k_crit'), n('k_cont'));
end

function c = method(discs, supports, lang)
c = cell(1, 0);
words = struct('bearings', {{'rulmanlar', 'bearings'}}, 'splines', {{['yüzer bir milin uçlarındaki yiv ' ...
    '(spline) bağlantıları'], 'the splines at the ends of a floating shaft'}});
named = cellfun(@(k) words.(k){2 - strcmp(lang, 'tr')}, supports(isfield(words, supports)), 'UniformOutput', false);
on = '';
if ~isempty(named)
    on = [' (' strjoin(named, gbd.ui.byLang(lang, ' ya da ', ', or ')) ')'];
end
if discs && strcmp(lang, 'tr')
    c{end + 1} = ['Diskli miller: iki basit mesnet' on ' arasında, ortasında disk m_d olan delikli bir kiriş. ' ...
        'Diskin frekansı orta noktadaki ' ...
        'rijitlikten (48·E·I/L³), milin kendi yayılı kütlesinin frekansı basit mesnetli kirişin ilk ' ...
        'modundan gelir; ikisi Dunkerley formülüyle birleşir (I eğilme atalet momenti [mm⁴], μ birim boy ' ...
        'kütlesi [kg/m], L açıklık [mm], E elastisite modülü [MPa], ρ çeliğin yoğunluğu [kg/mm³]):' newline ...
        'I = π·(d_o⁴ − d_i⁴)/64,  ω_d = √(1000·48·E·I/(L³·m_d)),  μ = 1000·ρ·π·(d_o² − d_i²)/4' newline ...
        'ω_s = (1000·π/L)²·√(10⁻⁶·E·I/μ),  1/ω_crit² = 1/ω_d² + 1/ω_s²'];
elseif discs
    c{end + 1} = ['Shafts with a disc: a hollow beam on two simple supports' on ' with the disc m_d at ' ...
        'mid-span. The disc frequency follows from the mid-span ' ...
        'stiffness (48·E·I/L³), that of the shaft''s own distributed mass from the first mode of a simply ' ...
        'supported beam; Dunkerley''s formula combines the two (I the second moment of area [mm⁴], μ the ' ...
        'mass per length [kg/m], L the span [mm], E the elastic modulus [MPa], ρ the density of the steel ' ...
        '[kg/mm³]):' newline ...
        'I = π·(d_o⁴ − d_i⁴)/64,  ω_d = √(1000·48·E·I/(L³·m_d)),  μ = 1000·ρ·π·(d_o² − d_i²)/4' newline ...
        'ω_s = (1000·π/L)²·√(10⁻⁶·E·I/μ),  1/ω_crit² = 1/ω_d² + 1/ω_s²'];
end
if strcmp(lang, 'tr')
    c = [c, {
        ['Pervane mili: pervane kütlesi m_p dış rulmandan a_p kadar taşar; mil, açıklığı L_p olan iki ' ...
         'basit (rijit) mesnet üzerinde taşan bir kiriştir, pervane nokta kütle, milin kendi kütlesi ' ...
         'ihmal edilir:' newline ...
         'ω_crit,prop = √(1000·3·E·I_prop/(a_p²·(L_p + a_p)·m_p))'], ...
        ['Ölçüt: kritik hız rpm''e çevrilir; sürekli hız aralığının üstü (k_cont) ile %20''lik payın ' ...
         '(k_crit) çarpımı kadar çalışma hızının üstünde olmalıdır (DYN-01):' newline ...
         'n_crit = 60·ω_crit/(2·π) ≥ n_lim = k_crit·k_cont·n']}];
else
    c = [c, {
        ['Propeller shaft: the propeller mass m_p overhangs the outer bearing by a_p; the shaft is an ' ...
         'overhung beam on two simple (rigid) supports L_p apart, the propeller a point mass, the shaft''s ' ...
         'own mass neglected:' newline ...
         'ω_crit,prop = √(1000·3·E·I_prop/(a_p²·(L_p + a_p)·m_p))'], ...
        ['Criterion: the critical speed in rpm must be above the running speed times the top of the ' ...
         'continuous speed range (k_cont) and the 20 % margin (k_crit) (DYN-01):' newline ...
         'n_crit = 60·ω_crit/(2·π) ≥ n_lim = k_crit·k_cont·n']}];
end
end

function d = design(names, spans)
% The relations of each shaft with its numbers.
d = cell(1, 0);
label = struct('in', {{'Giriş mili (in).', 'Input shaft (in).'}}, ...
    'mid', {{'Ara mil (mid).', 'Intermediate shaft (mid).'}}, ...
    'prop', {{'Pervane mili (prop).', 'Propeller shaft (prop).'}});
for j = 1:numel(names)
    x = names{j};
    o = ['d_o,' x];  i = ['d_i,' x];  I = ['I_' x];  wc = ['ω_crit,' x];
    lines = {{I, ['π·(' o '⁴ − ' i '⁴)/64'], @(v) pi / 64 * (v(o)^4 - v(i)^4), 'mm⁴'}};
    if strcmp(x, 'prop')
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
n = @(x) gbd.ui.fmt(x, lang);
[c, k, margin] = gbd.trace.guideChecks(checks, lang, {}, 'Units', V);
if k > 0
    q = checks(k).quantity;
    x = q(numel('n_crit,') + 1:end);
    pct = gbd.ui.fmt(100 * margin, lang, 'Significant', 2);
    ratio = '';
    if isKey(V, ['n_' x])
        ratio = sprintf(' n_crit,%s/n_%s = %s.', x, x, n(V(q).x / V(['n_' x]).x));
    end
    c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Belirleyici kontrol %s (pay %%%s).%s Kritik hız √(rijitlik/kütle) ile ' ...
        'değişir: daha kalın bir mil (I, d_o⁴ ile büyür), daha kısa bir açıklık ya da konsol ya da daha hafif ' ...
        'bir disk onu yükseltir.'], ['The check that governs is %s (margin %s %%).%s The critical speed goes ' ...
        'with √(stiffness/mass): a thicker shaft (I grows with d_o⁴), a shorter span or overhang or a ' ...
        'lighter disc raise it.']), q, pct, ratio);
end
if isKey(V, 'n_crit,prop')
    c{end + 1} = gbd.ui.byLang(lang, ['n_crit,prop yalnız öteleme modunun kritik hızıdır: pervanenin çapsal ' ...
        'atalet momentiyle ilk mod bunun yaklaşık yarısına inebilir, yani pervane milinin gerçek payı ' ...
        'burada okunandan küçüktür (Varsayımlar).'], ['n_crit,prop is the critical speed of the ' ...
        'translational mode alone: with the diametral inertia of the propeller the first mode can fall to ' ...
        'about half of it, so the real reserve of the propeller shaft is smaller than read here ' ...
        '(Assumptions).']);
end
end

function c = assumptions(lang)
c = {
    gbd.ui.byLang(lang, ['Model, rijit yataklarda öteleme modudur: yataklar ve gövde sonsuz rijittir; esnek ' ...
        'yataklarda ileri kritik hız daha düşüktür. Diskli millerde disk nokta kütledir ve milin yayılı ' ...
        'kütlesi Dunkerley formülüyle eklenir; pervane mili, kendi kütlesi ihmal edilen, ucunda nokta ' ...
        'kütle taşıyan bir kiriştir.'], ['The model is the translational mode on rigid bearings: the ' ...
        'bearings and the housing are infinitely stiff; on flexible bearings the forward critical speed ' ...
        'is lower. On the shafts with a disc the disc is a point mass and the shaft''s distributed mass is ' ...
        'added by Dunkerley''s formula; the propeller shaft is a beam carrying a point mass at its end, its ' ...
        'own mass neglected.'])
    gbd.ui.byLang(lang, ['Pervanenin çapsal atalet momenti dışarıda bırakılır: jiroskopik etki ve yörünge ' ...
        'dönmesi (whirl) modellenmez. Bu atalet hesaba katılınca dönmeyen ilk mod n_crit,prop değerinin ' ...
        'yaklaşık yarısına inebilir (T700 çalışmasında yaklaşık yarısı) ve geri yörünge dönmesi çalışma hızı ' ...
        'aralığına düşebilir.'], ['The diametral moment of inertia of the propeller is left out: the ' ...
        'gyroscopic effect and whirl are not modelled. With this inertia the first non-rotating mode can ' ...
        'fall to about half n_crit,prop (about half in the T700 study), and the backward whirl can fall ' ...
        'within the running speed range.'])
    gbd.ui.byLang(lang, ['Pervane milinin dengesizlikle uyarılan geri yörünge dönmesi (DYN-05) ve burulma ' ...
        'titreşimi (DYN-02) denetlenmez.'], ['The backward whirl of the propeller shaft excited by ' ...
        'unbalance (DYN-05) and the torsional vibration (DYN-02) are not checked.'])};
c = reshape(c, 1, []);
end
