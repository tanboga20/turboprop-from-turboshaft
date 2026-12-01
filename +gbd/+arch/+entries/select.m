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
%   The guide (gbd.trace.guide) reads the step: the counts the limits leave and the band
%   with their numbers, why the selected design and not the lightest one, the design of
%   each group, that this is the last step of the architecture run, and the fixed
%   assumptions of the rule. txt.guide adds the architecture's own items (the relations
%   of its ratio).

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
G = cell(1, 2);
for k = 1:2
    lang = {'tr', 'en'};
    lang = lang{k};
    base = struct('purpose', purpose(offset, lang), 'method', {method(offset, lang)}, ...
        'design', {design(offset)}, 'meaning', {meaning(V, checks, keys, keep, sel, tags, lang)}, ...
        'next', {next(lang)}, 'assumptions', {assumptions(V, lang)});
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

function c = purpose(offset, lang)
limits = byLang(lang, 'kütle sınırı ve kademelerin çevre hızı sınırları', ...
    'the mass limit and the pitch line speed limits of the stages');
if offset
    limits = byLang(lang, ['kütle sınırı, kademelerin çevre hızı sınırları ve en küçük eksen ' ...
        'kaçıklığı'], 'the mass limit, the pitch line speed limits of the stages and the smallest axis offset');
end
c = sprintf(byLang(lang, ['Bu adım geçerli tasarımlar arasından birini seçer. Önce %s uygulanır; kalanların ' ...
    'en hafifinin Δm yakınındakiler eşit hafif sayılır ve aralarında önceki projenin kuralı uygulanır: ' ...
    'önce iki planet kavramasında da hunting diş, sonra küçük oran hatası, sonra düşük kütle. Seçilen ' ...
    'tasarım önceki adımların anlattığı tasarımdır.'], ['This step selects one of the valid designs. ' ...
    'First %s are applied; those within Δm of the lightest of the rest count as equally light, and the ' ...
    'rule of the earlier project is applied among them: hunting teeth in both planet meshes first, ' ...
    'then a small ratio error, then a low mass. The selected design is the one the steps before ' ...
    'describe.']), limits);
end

function c = method(offset, lang)
if strcmp(lang, 'tr')
    sets = 'D_m = {k: m_k ≤ m_max},  D_v = {k ∈ D_m: v_j,k ≤ v_max,j},  n_keep = |D_v|';
    if offset
        sets = ['D_m = {k: m_k ≤ m_max},  D_v = {k ∈ D_m: v_j,k ≤ v_max,j},  D_e = {k ∈ D_v: a_1,k ≥ ' ...
            'a_1,min},  n_keep = |D_e|'];
    end
    c = {
        ['Sınırlar sırayla uygulanır; her biri, kendinden öncekilerden geçen tasarımları süzer (n_within ' ...
         'kütle sınırı içindekiler, n_plv ve n_offset çevre hızı ve kaçıklık sınırlarının elediği ' ...
         'tasarımlar; a_1,min verildiyse en küçük eksen kaçıklığı):' newline sets]
        ['Bant ve seçim kuralı: kalanların en hafifi m_min''dir; m_band = m_min + Δm''nin altındaki ' ...
         'tasarımlar (K) arasında değerler sözlük sırasıyla karşılaştırılır (turboprop-from-turboshaft, ' ...
         'Faz 1 seçim kuralı; h bütün planet kavramalarında hunting diş, 1 evet):' newline ...
         'K = {k: m_k ≤ m_min + Δm},  k* = arg min (1 − h_sp,k·h_pr,k, |i_k/i_target − 1|, m_k), k ∈ K']};
else
    sets = 'D_m = {k: m_k ≤ m_max},  D_v = {k ∈ D_m: v_j,k ≤ v_max,j},  n_keep = |D_v|';
    if offset
        sets = ['D_m = {k: m_k ≤ m_max},  D_v = {k ∈ D_m: v_j,k ≤ v_max,j},  D_e = {k ∈ D_v: a_1,k ≥ ' ...
            'a_1,min},  n_keep = |D_e|'];
    end
    c = {
        ['The limits are applied in turn; each filters the designs the ones before it leave (n_within ' ...
         'those within the mass limit, n_plv and n_offset the designs the pitch line speed and offset ' ...
         'limits remove; a_1,min the smallest axis offset, when given):' newline sets]
        ['Band and selection rule: the lightest of the rest is m_min; among the designs below ' ...
         'm_band = m_min + Δm (K) the values are compared in lexicographic order (turboprop-from-turboshaft, ' ...
         'Phase 1 selection rule; h hunting teeth in every planet mesh, 1 yes):' newline ...
         'K = {k: m_k ≤ m_min + Δm},  k* = arg min (1 − h_sp,k·h_pr,k, |i_k/i_target − 1|, m_k), k ∈ K']};
end
c = reshape(c, 1, []);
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

function c = meaning(V, checks, keys, keep, sel, tags, lang)
n = @(x) gbd.ui.fmt(x, lang);
c = gbd.trace.guideChecks(checks, lang, {'n_within', 'n_keep'});
if isempty(sel.best) || ~any(keep)
    c{end + 1} = byLang(lang, ['Sınırların hepsinden geçen tasarım yok: önceki adımlar, sınırı boşaltan ' ...
        'tasarımı (en hafifini) gösterir.'], ['No design passes all the limits: the steps before show the ' ...
        'design of the limit that emptied the set (its lightest).']);
    return
end
m = [keys.mass];
idx = find(keep);
[~, j] = min(m(idx));
light = keys(idx(j));
best = sel.best.key;
pct = @(x) gbd.ui.fmt(100 * x, lang, 'Significant', 2);
if best.mass == light.mass
    c{end + 1} = sprintf(byLang(lang, 'Seçilen tasarım en hafif tasarımdır (m_total = m_min = %s kg).', ...
        'The selected design is the lightest one (m_total = m_min = %s kg).'), n(best.mass));
elseif best.hunt && ~light.hunt && strcmp(lang, 'tr')
    c{end + 1} = sprintf(['Seçilen tasarım (%s kg) en hafif tasarımdan (%s kg) %s kg ağırdır, ama bant ' ...
        'içindedir: en hafif tasarımda iki planet kavramasının ikisinde birden hunting diş yoktur, ' ...
        'seçilende vardır; aynı diş çiftleri sürekli karşılaşmaz ve aşınma dişlere yayılır.'], ...
        n(best.mass), n(light.mass), gbd.ui.fmt(best.mass - light.mass, lang, 'Decimals', 2));
elseif best.hunt && ~light.hunt
    c{end + 1} = sprintf(['The selected design (%s kg) is %s kg heavier than the lightest one (%s kg) ' ...
        'but within the band: the lightest has no hunting teeth in both planet meshes, the selected one ' ...
        'has; the same tooth pairs do not keep meeting and wear spreads over the teeth.'], ...
        n(best.mass), gbd.ui.fmt(best.mass - light.mass, lang, 'Decimals', 2), n(light.mass));
elseif strcmp(lang, 'tr')
    c{end + 1} = sprintf(['Seçilen tasarım (%s kg) en hafif tasarımdan (%s kg) ağırdır, ama bant ' ...
        'içindedir ve oran hatası daha küçüktür: %%%s yerine %%%s.'], n(best.mass), n(light.mass), ...
        pct(best.ratio_err), pct(light.ratio_err));
else
    c{end + 1} = sprintf(['The selected design (%s kg) is heavier than the lightest one (%s kg) but ' ...
        'within the band, with a smaller ratio error: %s %% instead of %s %%.'], n(best.mass), ...
        n(light.mass), pct(best.ratio_err), pct(light.ratio_err));
end
groups = cell(1, 0);
for k = 1:numel(tags)
    name = ['m_total,' tags{k}];
    if isKey(V, name) && ~isnan(V(name).x)
        groups{end + 1} = sprintf('%s: %s kg', strrep(tags{k}, '=', ' = '), n(V(name).x)); %#ok<AGROW>
    end
end
if ~isempty(groups)
    c{end + 1} = sprintf(byLang(lang, ['Her grubun seçilen tasarımı: %s. Gruplar arasındaki fark, kaba ' ...
        'kütle modelinin belirsizliğine göre küçük olabilir.'], ['The selected design of each group: %s. ' ...
        'The difference between groups may be small against the uncertainty of the rough mass model.']), ...
        strjoin(groups, '; '));
end
end

function c = next(lang)
c = {byLang(lang, ['Bu, mimari koşusunun son adımıdır. Otomatik koşuda seçilen tasarım arch.select ' ...
    '(Mimari seçimi) adımında öbür mimarilerinkilerle sıralanır.'], ['This is the last step of the ' ...
    'architecture run. In an automatic run the selected design is ranked against those of the other ' ...
    'architectures in the step arch.select (Architecture selection).'])};
end

function c = assumptions(V, lang)
n = @(name) gbd.ui.fmt(V(name).x, lang);
c = {
    sprintf(byLang(lang, ['Δm = %s kg''lık bant önceki projenin seçim kuralıdır: bu yakınlıktaki tasarımlar ' ...
        'kaba kütle modelinde eşit hafif sayılır.'], ['The band Δm = %s kg is the selection rule of the ' ...
        'earlier project: designs this close count as equally light in the rough mass model.']), n('Δm'))
    byLang(lang, ['Planet kavramalarında hunting diş bir kural değil, bir tercihtir; birinci kademede ' ...
        'hunting diş kuraldır (diş sayısı kuralları).'], ['Hunting teeth in the planet meshes are a ' ...
        'preference, not a rule; in a first stage they are a rule (tooth-count rules).'])
    byLang(lang, ['Planetlerin faz ilişkisi ve kavrama sırası değerlendirilmez.'], ['The phasing of the ' ...
        'planets and the order of their meshes are not assessed.'])};
c = reshape(c, 1, []);
end
