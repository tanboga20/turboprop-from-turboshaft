function e = select(id, txt, src, D, group, tags, lim, sel, rows, in)
%SELECT Trace entry of the selection among the valid designs of an architecture.
%   e = gbd.arch.entries.select(id, txt, src, D, group, tags, lim, sel, rows, in)
%
%   id is the id of the entry and txt the texts the architecture gives: a struct with
%   title_tr, title_en, formula_tex, reference_tr, reference_en, note_tr and note_en.
%   D, group and lim are the designs, their groups and the limits given to
%   gbd.arch.select.pick, and sel its result: a struct with best, best_N, keep and why.
%   src is the source text of the number of valid designs (the search that found them),
%   tags names the groups in the row names (a cellstr, e.g. {'N=3', 'N=4'}), rows holds
%   the output rows that describe the selected design, which the architecture words (nx3
%   cell: name, value, unit; NaN values when none is selected) and in the legacy-form
%   inputs (i_target is read).
%   Inputs: the number of valid designs, m_max, the band of the selection, the target
%   ratio, the pitch line speed limit of each stage (v_max,k of the design keys, with the
%   source the stage entries give it, gbd.arch.entries.plvSource) and, for an
%   architecture with an axis offset (a key with an offset), offset_min. Outputs:
%   n_within, the designs within m_max; n_plv and, with an offset, n_offset, the designs
%   the pitch line speed and the offset then remove (why of pick); n_keep, the designs
%   left; m_min, the lightest of them, and n_band, those within the band of it; rows;
%   m_total of the selected design; then for each group its valid designs, those within
%   m_max and m_total of its selected design (NaN without one). Checks: n_within >= 1,
%   n_keep >= 1 and, when a design is kept, m_total <= m_min + band (without one, the
%   band has no values to check).
%   The guide (gbd.trace.guide) reads the step: the limits that apply (the offset filter
%   only when an offset limit is given, one pitch line speed limit per stage), the
%   counts they leave and the band with their numbers, why the selected design and not
%   the lightest one and what decided it (the band with the hunting key or with the ratio
%   error; the ratio errors written as the design part writes Δi/i, and said to print
%   alike when they do), the design of each group when there are two or more, the end of
%   the run, and the fixed assumptions of the rule (the rule meshes in one clause). The
%   texts follow the design keys the rule compares, those of the band (every design when
%   none is kept): hunting is named as a decider, and the hunting key 1 − h_k written in
%   the rule of an architecture that prefers no mesh, only when their hunting flags
%   differ; otherwise the rule says that the key does not separate them. What the rows
%   cannot tell comes from the
%   architecture in txt.guide:
%     hunt    the meshes whose hunting teeth the architecture names, a struct array with
%             symbol (the row of its flag, 'h_sp': a preferred mesh must have one, error
%             gbd:arch:hunt; '' for a rule mesh with no row), tr and en (its name,
%             'güneş-planet', 'sun-planet') and role: 'preference' for a mesh the
%             selection rule prefers, 'rule' for one the tooth-count rules require
%             (teeth.rules), stated with or without a preferred mesh; without hunt
%             the guide names no mesh and calls the key the hunting flag of the design
%             key
%     ranked  true when an automatic run ranks the selected design among those of the
%             other architectures (arch.select follows); false or none when the run
%             shows it
%     meshes  (optional) the preferred meshes named together, a struct with tr and en
%             ('dört planet kavramasının (…) hepsinde', 'all four planet meshes (…)'),
%             in place of the list of their names, for an architecture with many
%     groups  (optional) the groups read in the meaning, a cellstr in the order of tags
%             ('N,1 = 3, N,2 = 5'), in place of the tag read as it stands ('N1 = 3, N2 = 5')
%     offset  (optional) the symbol of the axis offset of a design in the relations of
%             the offset limit, 'a_1' by default (the centre distance of an offset first
%             stage: a_1,k, a_1,min); 'e' gives e_k and e_min
%   and txt.guide adds the architecture's own items (the relations of its ratios,
%   gbd.arch.entries.ratioItems).

keys = reshape([D.key], 1, []);
m = [keys.mass];
keep = sel.keep;
within = m <= lim.m_max;
m_min = min([m(keep), NaN]);
m_best = massOf(sel.best);
inputs = {
    'n_designs',  numel(D),          '–',   src
    'm_max',      lim.m_max,         'kg',  'parametre: m_max_kg'
    'Δm',         lim.select_band,   'kg',  'varsayım: rgb_inputs.select_band'
    'i_target',   in.i_target,       '–',   'iz: derived.ratio'
    };
v_max = keys(1).v_max;
for k = 1:numel(v_max)
    inputs(end + 1, :) = {sprintf('v_max,%d', k), v_max(k), 'm/s', gbd.arch.entries.plvSource()}; %#ok<AGROW>
end
out = {
    'n_within',  nnz(within),   '–'
    'n_plv',     sel.why.plv,   '–'
    };
if any(~isnan([keys.offset]))
    given = 'parametre: offset_min_mm';
    if isnan(lim.offset_min)
        given = [given ' ' gbd.ui.str('src_not_given', 'tr')];
    end
    inputs(end + 1, :) = {'offset_min', lim.offset_min, 'mm', given};
    out(end + 1, :) = {'n_offset', sel.why.offset, '–'};
end
out = [out; {
    'n_keep',    nnz(keep),                                  '–'
    'm_min',     m_min,                                      'kg'
    'n_band',    nnz(keep & m <= m_min + lim.select_band),   '–'
    }; rows; {
    'm_total',   m_best,                                     'kg'
    }];
for j = 1:numel(tags)
    out = [out; {    %#ok<AGROW>
        ['n_designs,' tags{j}],  nnz(group == j),            '–'
        ['n_within,' tags{j}],   nnz(within & group == j),   '–'
        ['m_total,' tags{j}],    massOf(sel.best_N{j}),      'kg'
        }];
end
checks = [gbd.trace.check('n_within', nnz(within), '>=', 1)
          gbd.trace.check('n_keep', nnz(keep), '>=', 1)];
if any(keep)
    checks = [checks; gbd.trace.check('m_total', m_best, '<=', m_min + lim.select_band)];
end
V = gbd.trace.guideValues(inputs, out);
offset = any(~isnan([keys.offset]));
limited = offset && ~isnan(lim.offset_min);    % an offset limit is given and applies
hunt = struct('symbol', {}, 'tr', {}, 'en', {}, 'role', {});
ranked = false;
phrase = [];
sym = 'a_1';
labels = cellfun(@(t) strrep(strrep(t, ',', ', '), '=', ' = '), tags, 'UniformOutput', false);
if isfield(txt, 'guide') && isstruct(txt.guide)
    if isfield(txt.guide, 'hunt')
        hunt = txt.guide.hunt;
    end
    if isfield(txt.guide, 'ranked')
        ranked = txt.guide.ranked;
    end
    if isfield(txt.guide, 'meshes')
        phrase = txt.guide.meshes;
    end
    if isfield(txt.guide, 'groups')
        labels = txt.guide.groups;
    end
    if isfield(txt.guide, 'offset')
        sym = txt.guide.offset;
    end
end
if any(strcmp({hunt.role}, 'preference') & cellfun(@isempty, {hunt.symbol}))
    error('gbd:arch:hunt', 'A preferred hunting mesh needs the symbol of its row (txt.guide.hunt).');
end
stages = numel(keys(1).v_max);
% the hunting flag separates the designs the rule compares (the band, or every design
% when none is kept) only when they differ in it
band = keep & m <= m_min + lim.select_band;
if ~any(band)
    band = true(size(keys));
end
split = numel(unique([keys(band).hunt])) > 1;
G = cell(1, 2);
for k = 1:2
    lang = {'tr', 'en'};
    lang = lang{k};
    base = struct('purpose', purpose(limited, stages, hunt, split, phrase, lang), ...
        'method', {method(offset, limited, hunt, split, sym, lang)}, 'design', {design(offset)}, ...
        'meaning', {meaning(V, checks, keys, keep, sel, tags, labels, hunt, phrase, lang)}, ...
        'next', {next(ranked, lang)}, 'assumptions', {assumptions(V, hunt, phrase, lang)});
    G{k} = guideOf(V, txt, base, lang);
end
e = assemble(id, txt, inputs, out, checks, G{:});
end

function m = massOf(L)
% The mass of a selected design; NaN when there is none.
m = NaN;
if ~isempty(L)
    m = L.key.mass;
end
end

% ---------------------------------------------------------------- the guide

function h = preferred(hunt)
% The meshes whose hunting teeth the selection prefers.
h = hunt(strcmp({hunt.role}, 'preference'));
end

function s = meshes(h, lang, phrase)
% The meshes h by name: 'the sun-planet and the planet-ring meshes'; phrase, when given,
% names them together.
names = gbd.ui.byLang(lang, {h.tr}, {h.en});
if ~isempty(phrase) && ~isempty(names)
    s = gbd.ui.byLang(lang, phrase.tr, phrase.en);
elseif isempty(names)
    s = '';
elseif isscalar(names)
    s = sprintf(gbd.ui.byLang(lang, '%s kavramasında', 'the %s mesh'), names{1});
else
    s = sprintf(gbd.ui.byLang(lang, '%s kavramalarının hepsinde', 'every one of the %s meshes'), ...
        joined(names, gbd.ui.byLang(lang, 've', 'and')));
    if numel(names) == 2
        s = sprintf(gbd.ui.byLang(lang, '%s kavramalarının ikisinde de', 'both the %s meshes'), ...
            joined(names, gbd.ui.byLang(lang, 've', 'and the')));
    end
end
end

function s = joined(c, word)
% 'a', 'a and b', 'a, b and c'.
if numel(c) < 2
    s = strjoin(c, '');
else
    s = [strjoin(c(1:end - 1), ', ') ' ' word ' ' c{end}];
end
end

function c = purpose(limited, stages, hunt, split, phrase, lang)
limits = gbd.ui.byLang(lang, 'kütle sınırı ve kademenin çevre hızı sınırı', ...
    'the mass limit and the pitch line speed limit of the stage');
if stages > 1
    limits = gbd.ui.byLang(lang, 'kütle sınırı ve kademelerin çevre hızı sınırları', ...
        'the mass limit and the pitch line speed limits of the stages');
end
if limited
    limits = [limits gbd.ui.byLang(lang, ' ile en küçük eksen kaçıklığı', ' and the smallest axis offset')];
end
h = preferred(hunt);
if ~isempty(h)
    rule = sprintf(gbd.ui.byLang(lang, 'önce %s hunting diş, sonra küçük oran hatası, sonra düşük kütle', ...
        'hunting teeth in %s first, then a small ratio error, then a low mass'), meshes(h, lang, phrase));
elseif split
    rule = gbd.ui.byLang(lang, 'önce tasarım anahtarının hunting bayrağı, sonra küçük oran hatası, sonra düşük kütle', ...
        'the hunting flag of the design key first, then a small ratio error, then a low mass');
else
    rule = gbd.ui.byLang(lang, 'önce küçük oran hatası, sonra düşük kütle', 'a small ratio error first, then a low mass');
end
c = sprintf(gbd.ui.byLang(lang, ['Bu adım geçerli tasarımlar arasından birini seçer. Önce %s uygulanır; kalanlardan ' ...
    'en hafifine en çok Δm uzak olanlar eşit hafif sayılır ve aralarında önceki projenin kuralı uygulanır: ' ...
    '%s. Seçilen tasarım önceki adımların anlattığı tasarımdır.'], ['This step selects one of the valid ' ...
    'designs. First %s are applied; those within Δm of the lightest of the rest count as equally light, and ' ...
    'the rule of the earlier project is applied among them: %s. The selected design is the one the steps ' ...
    'before describe.']), limits, rule);
end

function c = method(offset, limited, hunt, split, sym, lang)
tr = strcmp(lang, 'tr');
sets = 'D_m = {k: m_k ≤ m_max},  D_v = {k ∈ D_m: v_j,k ≤ v_max,j},  n_keep = |D_v|';
if limited
    [ok, lo] = deal(subscript(sym, 'k'), subscript(sym, 'min'));    % a_1,k and a_1,min; e_k and e_min
    sets = ['D_m = {k: m_k ≤ m_max},  D_v = {k ∈ D_m: v_j,k ≤ v_max,j},  D_e = {k ∈ D_v: ' ok ' ≥ ' ...
        lo '},  n_keep = |D_e|'];
    limits = gbd.ui.byLang(lang, ['(n_within kütle sınırı içindekiler, n_plv ve n_offset çevre hızı ve ' ...
        'kaçıklık sınırlarının elediği tasarımlar; ' ok ' tasarımın eksen kaçıklığı, ' lo ' en küçük eksen ' ...
        'kaçıklığı)'], ['(n_within those within the mass limit, n_plv and n_offset the designs the pitch line ' ...
        'speed and offset limits remove; ' ok ' the axis offset of a design, ' lo ' the smallest axis ' ...
        'offset)']);
elseif offset
    limits = gbd.ui.byLang(lang, ['(n_within kütle sınırı içindekiler, n_plv çevre hızı sınırının elediği ' ...
        'tasarımlar; en küçük eksen kaçıklığı verilmediğinden kaçıklık sınırı uygulanmaz, n_offset = 0)'], ...
        ['(n_within those within the mass limit, n_plv the designs the pitch line speed limit removes; no ' ...
        'smallest axis offset is given, so no offset limit applies, n_offset = 0)']);
else
    limits = gbd.ui.byLang(lang, ['(n_within kütle sınırı içindekiler, n_plv çevre hızı sınırının elediği ' ...
        'tasarımlar)'], ['(n_within those within the mass limit, n_plv the designs the pitch line speed ' ...
        'limit removes)']);
end
h = preferred(hunt);
sep = gbd.ui.byLang(lang, '; ', ', ');
if ~isempty(h)
    sym = cellfun(@(x) [x ',k'], {h.symbol}, 'UniformOutput', false);
    key = ['1 − ' strjoin(sym, '·') sep];
    each = arrayfun(@(x) sprintf(gbd.ui.byLang(lang, '%s %s kavramasında', '%s in the %s mesh'), x.symbol, ...
        gbd.ui.byLang(lang, x.tr, x.en)), h, 'UniformOutput', false);
    define = sprintf(gbd.ui.byLang(lang, 'hunting diş: %s; 1 evet', 'hunting teeth: %s; 1 yes'), strjoin(each, ', '));
elseif split
    key = ['1 − h_k' sep];
    define = gbd.ui.byLang(lang, 'h_k tasarım anahtarının hunting bayrağı, 1 evet', ...
        'h_k the hunting flag of the design key, 1 yes');
elseif ~isempty(hunt)
    key = '';
    define = gbd.ui.byLang(lang, ['hunting dişi kural olan kavramaları her tasarım sağladığından hunting ' ...
        'anahtarı tasarımları ayırmaz'], ['every design meets the hunting rule of its meshes, so the hunting ' ...
        'key does not separate them']);
else
    key = '';
    define = gbd.ui.byLang(lang, ['her tasarımın hunting bayrağı aynı olduğundan bu anahtar tasarımları ' ...
        'ayırmaz'], 'every design has the same hunting flag, so that key does not separate them');
end
rule = ['K = {k: m_k ≤ m_min + Δm},  k* = arg min (' key '|i_k/i_target − 1|' sep 'm_k), k ∈ K'];
if tr
    c = {
        ['Sınırlar sırayla uygulanır; her biri, kendinden öncekilerden geçen tasarımları süzer ' limits ':' ...
         newline sets]
        ['Bant ve seçim kuralı: kalanların en hafifi m_min''dir; m_band = m_min + Δm''nin altındaki ' ...
         'tasarımlar (K) arasında değerler sözlük sırasıyla karşılaştırılır (turboprop-from-turboshaft, ' ...
         'Faz 1 seçim kuralı; ' define '):' newline rule]};
else
    c = {
        ['The limits are applied in turn; each filters the designs the ones before it leave ' limits ':' ...
         newline sets]
        ['Band and selection rule: the lightest of the rest is m_min; among the designs below ' ...
         'm_band = m_min + Δm (K) the values are compared in lexicographic order (turboprop-from-turboshaft, ' ...
         'Phase 1 selection rule; ' define '):' newline rule]};
end
c = reshape(c, 1, []);
end

function s = subscript(sym, x)
% The symbol sym with the index x added to its subscript: a_1,k of a_1, e_k of e.
if contains(sym, '_')
    s = [sym ',' x];
else
    s = [sym '_' x];
end
end

function d = design(offset)
% The counts the limits leave and the band with their numbers.
if offset
    keep = {'n_keep', 'n_within − n_plv − n_offset', @(v) v('n_within') - v('n_plv') - v('n_offset')};
else
    keep = {'n_keep', 'n_within − n_plv', @(v) v('n_within') - v('n_plv')};
end
d = {{'Sınırlardan kalan tasarımlar ve bant.', 'Designs left by the limits, and the band.', keep, ...
    {'m_band', 'm_min + Δm', @(v) v('m_min') + v('Δm'), 'kg'}}};
end

function c = meaning(V, checks, keys, keep, sel, tags, labels, hunt, phrase, lang)
n = @(x) gbd.ui.fmt(x, lang);
c = gbd.trace.guideChecks(checks, lang, {'n_within', 'n_keep'}, 'Units', V);
if isempty(sel.best) || ~any(keep)
    c{end + 1} = gbd.ui.byLang(lang, ['Sınırların hepsinden geçen tasarım yok: önceki adımlar, sınırı boşaltan ' ...
        'tasarımı (en hafifini) gösterir.'], ['No design passes all the limits: the steps before show the ' ...
        'design of the limit that emptied the set (its lightest).']);
    return
end
m = [keys.mass];
idx = find(keep);
[~, j] = min(m(idx));
light = keys(idx(j));
best = sel.best.key;
pct = @(x) gbd.trace.guideNumber(100 * x, lang, 'Unit', '%', 'Attach', true);   % as the design part
h = preferred(hunt);
where = strrep(strrep(meshes(h, lang, phrase), 'ikisinde de', 'ikisinde birden'), 'hepsinde', 'hepsinde birden');
if isempty(where)
    where = gbd.ui.byLang(lang, 'tasarım anahtarının saydığı kavramalarda', 'the meshes its design key counts');
end
band = n(V('Δm').x);
if best.mass == light.mass
    c{end + 1} = sprintf(gbd.ui.byLang(lang, 'Seçilen tasarım en hafif tasarımdır (m_total = m_min = %s kg).', ...
        'The selected design is the lightest one (m_total = m_min = %s kg).'), n(best.mass));
elseif best.hunt && ~light.hunt
    if strcmp(lang, 'tr')
        c{end + 1} = sprintf(['Seçilen tasarım (%s kg) en hafif tasarımdan (%s kg) %s kg ağırdır, ama bant ' ...
            'içindedir: en hafif tasarımda %s hunting diş yoktur, seçilende vardır; aynı diş çiftleri sürekli ' ...
            'karşılaşmaz ve aşınma dişlere yayılır.'], n(best.mass), n(light.mass), ...
            gbd.ui.fmt(best.mass - light.mass, lang, 'Decimals', 2), where);
    else
        c{end + 1} = sprintf(['The selected design (%s kg) is %s kg heavier than the lightest one (%s kg) ' ...
            'but within the band: the lightest does not have hunting teeth in %s, the selected one has; the ' ...
            'same tooth pairs do not keep meeting and wear spreads over the teeth.'], n(best.mass), ...
            gbd.ui.fmt(best.mass - light.mass, lang, 'Decimals', 2), n(light.mass), where);
    end
    if isempty(h)
        decider = gbd.ui.byLang(lang, 'tasarım anahtarının hunting bayrağı', 'the hunting flag of the design key');
    else
        decider = gbd.ui.byLang(lang, 'hunting tercihi', 'the hunting preference');
    end
    c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Seçimi bant Δm = %s kg ve %s belirler: bant daraldıkça seçilen ' ...
        'tasarım en hafif tasarıma yaklaşır.'], ['The band Δm = %s kg and %s decide the choice: as the band ' ...
        'narrows, the selected design approaches the lightest one.']), band, decider);
elseif ~strcmp(pct(best.ratio_err), pct(light.ratio_err))
    % "X yerine Y": Y instead of X
    c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Seçilen tasarım (%s kg) en hafif tasarımdan (%s kg) ağırdır, ' ...
        'ama bant içindedir ve oran hatası daha küçüktür: %s yerine %s.'], ['The selected design (%s kg) is ' ...
        'heavier than the lightest one (%s kg) but within the band, with a smaller ratio error: %s instead of ' ...
        '%s.']), n(best.mass), n(light.mass), ...
        pct(gbd.ui.byLang(lang, light.ratio_err, best.ratio_err)), ...
        pct(gbd.ui.byLang(lang, best.ratio_err, light.ratio_err)));
else
    c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Seçilen tasarım (%s kg) en hafif tasarımdan (%s kg) ağırdır, ' ...
        'ama bant içindedir; oran hataları yazılan basamaklarda aynıdır (%s), seçim yuvarlanmamış değerleri ' ...
        'karşılaştırır ve seçilenin oran hatası daha küçüktür.'], ['The selected design (%s kg) is heavier ' ...
        'than the lightest one (%s kg) but within the band; to the printed digits their ratio errors are the ' ...
        'same (%s), and the selection compares the unrounded values, in which that of the selected one is ' ...
        'smaller.']), n(best.mass), n(light.mass), pct(best.ratio_err));
end
if ~(best.mass == light.mass || (best.hunt && ~light.hunt))
    c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Seçimi bant Δm = %s kg ve oran hatası belirler: bant daraldıkça ' ...
        'seçilen tasarım en hafif tasarıma yaklaşır.'], ['The band Δm = %s kg and the ratio error decide the ' ...
        'choice: as the band narrows, the selected design approaches the lightest one.']), band);
end
groups = cell(1, 0);
for k = 1:numel(tags)
    name = ['m_total,' tags{k}];
    if isKey(V, name) && ~isnan(V(name).x)         % the group as labels reads it ('N = 3')
        groups{end + 1} = sprintf('%s: %s kg', labels{k}, n(V(name).x)); %#ok<AGROW>
    end
end
if numel(groups) > 1
    c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Her grubun seçilen tasarımı: %s. Gruplar arasındaki fark, kaba ' ...
        'kütle modelinin belirsizliğine göre küçük olabilir.'], ['The selected design of each group: %s. ' ...
        'The difference between groups may be small against the uncertainty of the rough mass model.']), ...
        strjoin(groups, '; '));
end
end

function c = next(ranked, lang)
if ranked
    c = {gbd.ui.byLang(lang, ['Bu, mimari koşusunun son adımıdır. Seçilen tasarım arch.select (Mimari seçimi) ' ...
        'adımında öbür mimarilerinkilerle sıralanır.'], ['This is the last step of the architecture run. The ' ...
        'selected design is ranked against those of the other architectures in arch.select (Architecture ' ...
        'selection).'])};
else
    c = {gbd.ui.byLang(lang, 'Bu, koşunun son adımıdır: seçilen tasarım gösterilir.', ...
        'This is the last step of the run: the selected design is shown.')};
end
end

function c = assumptions(V, hunt, phrase, lang)
n = @(name) gbd.ui.fmt(V(name).x, lang);
c = {sprintf(gbd.ui.byLang(lang, ['Δm = %s kg''lık bant önceki projenin seçim kuralıdır: bu yakınlıktaki tasarımlar ' ...
    'kaba kütle modelinde eşit hafif sayılır.'], ['The band Δm = %s kg is the selection rule of the ' ...
    'earlier project: designs this close count as equally light in the rough mass model.']), n('Δm'))};
parts = cell(1, 0);
h = preferred(hunt);
if ~isempty(h)
    names = gbd.ui.byLang(lang, {h.tr}, {h.en});
    if ~isempty(phrase)
        where = gbd.ui.byLang(lang, phrase.tr, phrase.en);
    elseif isscalar(names)
        where = sprintf(gbd.ui.byLang(lang, '%s kavramasında', 'the %s mesh'), names{1});
    else
        where = sprintf(gbd.ui.byLang(lang, '%s kavramalarında', 'the %s meshes'), ...
            joined(names, gbd.ui.byLang(lang, 've', 'and')));
    end
    parts{end + 1} = sprintf(gbd.ui.byLang(lang, '%s hunting diş bir kural değil, bir tercihtir', ...
        'Hunting teeth in %s are a preference, not a rule'), where);
end
rules = hunt(strcmp({hunt.role}, 'rule'));
if ~isempty(rules)
    % the rule meshes in one clause; the contrast only after a preference
    names = joined(gbd.ui.byLang(lang, {rules.tr}, {rules.en}), gbd.ui.byLang(lang, 've', 'and'));
    one = isscalar(rules);
    if isempty(parts)
        parts{end + 1} = sprintf(gbd.ui.byLang(lang, '%s %s hunting diş bir kuraldır (diş sayısı kuralları)', ...
            'Hunting teeth in the %s %s are a rule (tooth-count rules)'), names, ...
            gbd.ui.byLang(lang, pick(one, 'kavramasında', 'kavramalarında'), pick(one, 'mesh', 'meshes')));
    else
        parts{end + 1} = sprintf(gbd.ui.byLang(lang, '%s %s ise bir kuraldır (diş sayısı kuralları)', ...
            'in the %s %s they are a rule (tooth-count rules)'), names, ...
            gbd.ui.byLang(lang, pick(one, 'kavramasında', 'kavramalarında'), pick(one, 'mesh', 'meshes')));
    end
end
if ~isempty(parts)
    c{end + 1} = [gbd.ui.upperFirst(strjoin(parts, '; '), lang) '.'];
end
end

function s = pick(one, a, b)
% a for one, b for several.
if one
    s = a;
else
    s = b;
end
end
