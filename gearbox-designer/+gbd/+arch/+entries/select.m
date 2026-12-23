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
%   Inputs: the number of valid designs, the band of the selection, the target ratio,
%   the pitch line speed limit of each stage (v_max,k of the design keys, with the source
%   the stage entries give it, gbd.arch.entries.plvSource) and, for an architecture with
%   an axis offset (a key with an offset), offset_min. Outputs: n_plv and, with an offset,
%   n_offset, the designs the pitch line speed and the offset then remove (why of pick);
%   n_keep, the designs left; m_min, the lightest of them, and n_band, those within the
%   band of it; rows; m_total of the selected design; then for each group its valid
%   designs and m_total of its selected design (NaN without one). Checks: n_keep >= 1
%   and, when a design is kept, m_total <= m_min + band (without one, the band has no
%   values to check).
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
%   With a chosen design (in.stage: gbd.arch.stage.only) the run did not search: the entry
%   describes the design and its limits (chosenSelect).
%   txt.guide adds the architecture's own items (the relations of its ratios,
%   gbd.arch.entries.ratioItems).

if isfield(in, 'stage')                     % the run built a chosen design
    e = chosenSelect(id, txt, D, lim, sel, rows, in);
    return
end
keys = reshape([D.key], 1, []);
m = [keys.mass];
keep = sel.keep;
m_min = min([m(keep), NaN]);
m_best = massOf(sel.best);
inputs = {
    'n_designs',  numel(D),          '–',   src
    'Δm',         lim.select_band,   'kg',  'varsayım: rgb_inputs.select_band'
    'i_target',   in.i_target,       '–',   'iz: derived.ratio'
    };
v_max = keys(1).v_max;
for k = 1:numel(v_max)
    inputs(end + 1, :) = {sprintf('v_max,%d', k), v_max(k), 'm/s', gbd.arch.entries.plvSource()}; %#ok<AGROW>
end
out = {'n_plv', sel.why.plv, '–'};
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
        ['m_total,' tags{j}],    massOf(sel.best_N{j}),      'kg'
        }];
end
checks = gbd.trace.check('n_keep', nnz(keep), '>=', 1);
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
    base = struct('purpose', purpose(limited, hunt, split, lang), ...
        'method', {method(V, offset, limited, hunt, split, sym, lang)}, 'design', {design(offset)}, ...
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
% The meshes h by name: 'in both the sun-planet and the planet-ring mesh'; phrase, when
% given, names them together.
names = gbd.ui.byLang(lang, {h.tr}, {h.en});
if ~isempty(phrase) && ~isempty(names)
    s = gbd.ui.byLang(lang, phrase.tr, phrase.en);
elseif isempty(names)
    s = gbd.ui.byLang(lang, 'bütün kavramalarda', 'every mesh');
elseif isscalar(names)
    s = sprintf(gbd.ui.byLang(lang, '%s kavramasında', 'the %s mesh'), names{1});
elseif numel(names) == 2
    s = sprintf(gbd.ui.byLang(lang, '%s ve %s kavramalarının ikisinde de', 'both the %s and the %s mesh'), names{:});
else
    s = sprintf(gbd.ui.byLang(lang, '%s kavramalarının hepsinde', 'every one of the %s meshes'), ...
        joined(names, gbd.ui.byLang(lang, 've', 'and')));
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

function c = purpose(limited, hunt, split, lang)
if limited
    limits = gbd.ui.byLang(lang, ['Önce bir kademesi çevre hızı sınırını aşan tasarımlar çıkarılır. Eksen kaçıklığı ' ...
        'istenen en küçük değerin altında olanlar da çıkarılır.'], ['First the designs are dropped in which a stage ' ...
        'is above its pitch line speed limit. Those with an axis offset below the smallest one asked for are ' ...
        'dropped too.']);
else
    limits = gbd.ui.byLang(lang, 'Önce bir kademesi çevre hızı sınırını aşan tasarımlar çıkarılır.', ...
        'First the designs are dropped in which a stage is above its pitch line speed limit.');
end
if ~isempty(preferred(hunt)) || split
    rule = gbd.ui.byLang(lang, ['Bunların arasında önce diş sayıları aralarında asal olan (hunting) seçilir. Sonra ' ...
        'oran hatasına, en son kütleye bakılır.'], ['Among these a design with hunting tooth counts goes first. ' ...
        'Then the ratio error counts, and last the mass.']);
else
    rule = gbd.ui.byLang(lang, 'Bunların arasında önce oran hatasına, sonra kütleye bakılır.', ...
        'Among these the ratio error counts first, then the mass.');
end
c = [gbd.ui.byLang(lang, ['Bu adım, geçerli tasarımlardan birini seçer. Geçerli tasarım, bütün dayanım ve ölçü ' ...
    'kontrollerini geçen tasarımdır. '], ['This step selects one of the valid designs. A valid design passes every ' ...
    'strength and size check. ']) limits gbd.ui.byLang(lang, [' Kalanların en hafifine çok yakın olanlar eşit hafif ' ...
        'sayılır. '], ...
    ' Those very close to the lightest of the rest count as equally light. ') rule];
end

function c = method(V, offset, limited, hunt, split, sym, lang)
item = @gbd.trace.guideItem;
band = gbd.ui.fmt(V('Δm').x, lang);
sets = 'D_v = {k: v_j,k ≤ v_max,j},  n_keep = |D_v|';
count = 'n_offset';
limits = gbd.ui.byLang(lang, ['Hiçbir kademenin çevre hızı kendi sınırını aşamaz. Çevre hızı, dişlerin birbirine ' ...
    'değdiği yerdeki hızdır. Sınırı aşan tasarımların sayısı n_plv, kalanlarınki n_keep satırındadır.'], ...
    ['No stage may run above its own pitch line speed limit. The pitch line speed is the speed at which the teeth ' ...
    'meet. The row n_plv counts the designs above the limit, the row n_keep those that remain.']);
if limited
    [ok, lo] = deal(subscript(sym, 'k'), subscript(sym, 'min'));    % a_1,k and a_1,min; e_k and e_min
    sets = ['D_v = {k: v_j,k ≤ v_max,j},  D_e = {k ∈ D_v: ' ok ' ≥ ' lo '},  n_keep = |D_e|'];
    limits = [limits gbd.ui.byLang(lang, [' Sonra eksen kaçıklığına bakılır. Eksen kaçıklığı, pervane milinin ' ...
        'ekseni ile motor milinin ekseni arasındaki uzaklıktır (' ok '). Girilen en küçük değerden (' lo ') küçük ' ...
        'olanlar çıkarılır. Sayıları ' count ' satırındadır.'], [' Then the axis offset is checked. The axis offset ' ...
        'is the distance between the propeller shaft axis and the engine shaft axis (' ok '). Designs below the ' ...
        'smallest value entered (' lo ') are dropped. The row ' count ' counts them.'])];
elseif offset
    limits = [limits gbd.ui.byLang(lang, [' En küçük eksen kaçıklığı girilmedi. Bu yüzden eksen kaçıklığı için ' ...
        'tasarım çıkarılmaz (' count ' = 0).'], [' No smallest axis offset was entered, so no limit applies to the ' ...
        'axis offset (' count ' = 0).'])];
end
h = preferred(hunt);
sep = gbd.ui.byLang(lang, '; ', ', ');
if ~isempty(h)
    keys = cellfun(@(x) [x ',k'], {h.symbol}, 'UniformOutput', false);
    key = ['1 − ' strjoin(keys, '·') sep];
    each = arrayfun(@(x) sprintf(gbd.ui.byLang(lang, '%s kavraması için %s', 'for the %s mesh %s'), ...
        gbd.ui.byLang(lang, x.tr, x.en), x.symbol), h, 'UniformOutput', false);
    define = [gbd.ui.byLang(lang, ['Önce diş sayıları aralarında asal olan gelir. Öyleyse h değeri 1, değilse 0 olur: '], ...
        'Hunting tooth counts come first. The value h is then 1, otherwise 0: ') strjoin(each, ', ') '.'];
elseif split
    key = ['1 − h_k' sep];
    define = gbd.ui.byLang(lang, ['Önce, bütün kavramalarında diş sayıları aralarında asal olan gelir. Öyleyse h_k ' ...
        'değeri 1, değilse 0 olur.'], ['Designs with hunting tooth counts in every mesh come first. The value h_k ' ...
        'is then 1, otherwise 0.']);
elseif ~isempty(hunt)
    key = '';
    define = gbd.ui.byLang(lang, ['Kural gereği her tasarımda bu kavramaların diş sayıları aralarında asaldır. Bu ' ...
        'yüzden seçimi bu ölçüt belirlemez.'], ['By rule the tooth counts of these meshes are hunting in every ' ...
        'design. This criterion therefore does not separate the designs.']);
else
    key = '';
    define = gbd.ui.byLang(lang, ['Diş sayılarının aralarında asal olup olmaması seçimi belirlemez, çünkü bütün ' ...
        'tasarımlarda aynıdır.'], ['Hunting tooth counts do not separate the designs, because they are the same in ' ...
        'all of them.']);
end
c = {};
if ~isempty(key)                            % the criterion, where it plays a part
    c = {gbd.ui.byLang(lang, ['İki dişlinin diş sayılarının 1 dışında ortak böleni yoksa bu sayılar aralarında ' ...
        'asaldır (hunting). O zaman her diş karşı dişlinin bütün dişlerine sırayla değer ve aşınma eşit dağılır.'], ['The ' ...
        'tooth counts of two gears are hunting if they share no divisor but 1. Each tooth then meets every tooth of ' ...
        'the other gear in turn, so the wear is even.'])};
end
rule = ['K = {k: m_k ≤ m_min + Δm},  k* = arg min (' key '|i_k/i_target − 1|' sep 'm_k), k ∈ K'];
relations = {
    item(limits, sets)
    item([sprintf(gbd.ui.byLang(lang, ['En hafif tasarımdan en çok %s kg ağır olan tasarımlar eşit hafif sayılır, ' ...
        'çünkü kütle hesabı kabadır.'], ['Designs at most %s kg heavier than the lightest one count as equally ' ...
        'light, because the mass estimate is rough.']), band) ' ' define gbd.ui.byLang(lang, [' Eşitlik sürerse ' ...
        'oran hatası küçük olan, o da eşitse hafif olan öne geçer. Formülde K eşit hafif sayılanları, k* seçilen ' ...
        'tasarımı gösterir.'], ...
        [' If designs are still equal, the smaller ratio error leads, then the lower mass. In the formula K holds ' ...
        'the equally light designs, and k* is the selected one.'])], rule)};
c = [reshape(relations, 1, []), c];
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
    keep = {'n_keep', 'n_designs − n_plv − n_offset', @(v) v('n_designs') - v('n_plv') - v('n_offset')};
else
    keep = {'n_keep', 'n_designs − n_plv', @(v) v('n_designs') - v('n_plv')};
end
d = {{'Kalan tasarımlar, eşit hafif sayılmanın sınırı.', 'The designs left and the limit of equally light.', keep, ...
    {'m_band', 'm_min + Δm', @(v) v('m_min') + v('Δm'), 'kg'}}};
end

function c = meaning(V, checks, keys, keep, sel, tags, labels, hunt, phrase, lang)
n = @(x) gbd.ui.fmt(x, lang);
c = gbd.trace.guideChecks(checks, lang, {'n_keep'}, 'Units', V);
if isempty(sel.best) || ~any(keep)
    c{end + 1} = gbd.ui.byLang(lang, ['Geçerli tasarımların hiçbiri bu sınırların hepsinden geçmiyor. Önceki ' ...
        'adımlar, son tasarımları da çıkaran sınıra takılan en hafif tasarımı gösterir.'], ['None of the valid ' ...
        'designs passes all of these limits. The steps before show the lightest design stopped by the limit that ' ...
        'dropped the last of them.']);
    return
end
m = [keys.mass];
idx = find(keep);
[~, j] = min(m(idx));
light = keys(idx(j));
best = sel.best.key;
pct = @(x) gbd.trace.guideNumber(100 * x, lang, 'Unit', '%', 'Attach', true);   % as the design part
band = n(V('Δm').x);
if best.mass == light.mass
    c{end + 1} = sprintf(gbd.ui.byLang(lang, 'Seçilen tasarım aynı zamanda en hafif tasarımdır: %s kg.', ...
        'The selected design is also the lightest one: %s kg.'), gbd.ui.fmtShort(best.mass, lang));
else
    more = sprintf(gbd.ui.byLang(lang, ['Seçilen tasarım %s kg, en hafif tasarım %s kg. Aralarındaki fark küçük ' ...
        'olduğu için (%s kg) ikisi eşit hafif sayılır.'], ['The selected design is %s kg, the lightest one %s kg. ' ...
        'The difference between them is small (%s kg), so both count as equally light.']), n(best.mass), n(light.mass), ...
        gbd.ui.fmt(best.mass - light.mass, lang, 'Decimals', 2));
    if best.hunt && ~light.hunt
        c{end + 1} = [more ' ' sprintf(gbd.ui.byLang(lang, ['Seçilen tasarımda %s diş sayıları aralarında asaldır, ' ...
            'en hafif tasarımda bu sağlanmaz. Aralarında asal olunca aynı iki diş hep birbirine rastlamaz ve aşınma ' ...
            'bütün dişlere dağılır.'], ['The tooth counts of %s are hunting in the selected design but not in the ' ...
            'lightest one. With hunting tooth counts the same two teeth do not keep meeting, and the wear spreads ' ...
            'over all teeth.']), meshes(preferred(hunt), lang, phrase))];
        decider = gbd.ui.byLang(lang, 'diş sayılarının aralarında asal olması', 'the hunting tooth counts');
    elseif ~strcmp(pct(best.ratio_err), pct(light.ratio_err))
        c{end + 1} = [more ' ' sprintf(gbd.ui.byLang(lang, ['Seçilen tasarımın oran hatası daha küçüktür: %s, en ' ...
            'hafif tasarımınki %s.'], 'The ratio error of the selected design is smaller: %s against %s.'), ...
            pct(best.ratio_err), pct(light.ratio_err))];
        decider = gbd.ui.byLang(lang, 'oran hatası', 'the ratio error');
    else
        c{end + 1} = [more ' ' sprintf(gbd.ui.byLang(lang, ['Oran hataları yazılan basamaklarda aynıdır (%s). ' ...
            'Uygulama yuvarlanmamış değerleri karşılaştırır, seçilen tasarımınki daha küçüktür.'], ['Their ratio ' ...
            'errors are the same in the digits shown (%s). The app compares the unrounded values, and that of the ' ...
            'selected design is smaller.']), pct(best.ratio_err))];
        decider = gbd.ui.byLang(lang, 'oran hatası', 'the ratio error');
    end
    c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Bu seçimi iki şey belirledi: eşit sayılan kütle farkı (%s kg) ve %s. ' ...
        'Eşit sayılan fark küçültülürse seçilen tasarım en hafif tasarıma yaklaşır.'], ['Two things decided this ' ...
        'choice: the mass difference counted as equal (%s kg) and %s. With a smaller difference the selected design ' ...
        'moves towards the lightest one.']), band, decider);
end
groups = cell(1, 0);
for k = 1:numel(tags)
    name = ['m_total,' tags{k}];
    if isKey(V, name) && ~isnan(V(name).x)         % the group as labels reads it ('N = 3')
        groups{end + 1} = sprintf(gbd.ui.byLang(lang, '%s için %s kg', '%s: %s kg'), labels{k}, n(V(name).x)); %#ok<AGROW>
    end
end
if numel(groups) > 1
    c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Her grubun kendi seçilen tasarımı da vardır (%s). Gruplar arasındaki ' ...
        'küçük bir fark, kaba kütle hesabının belirsizliği içinde kalabilir.'], ['Each group also has its own ' ...
        'selected design (%s). A small difference between groups may lie within the uncertainty of the rough mass ' ...
        'estimate.']), ...
        strjoin(groups, '; '));
end
end

function c = next(ranked, lang)
if ranked
    c = {gbd.ui.byLang(lang, ['Bu, bir düzenin kendi hesabının son adımıdır. Seçilen tasarım, arch.select (Düzen ' ...
        'seçimi) adımında diğer düzenlerin tasarımlarıyla karşılaştırılır.'], ['This is the last step of the ' ...
        'calculation of one arrangement. The selected design is compared with those of the other arrangements in ' ...
        'arch.select (Choice of the arrangement).'])};
else
    c = {gbd.ui.byLang(lang, 'Bu, hesabın son adımıdır. Seçilen tasarım sonuç olarak gösterilir.', ...
        'This is the last step of the calculation. The selected design is shown as the result.')};
end
end

function c = assumptions(V, hunt, phrase, lang)
c = {sprintf(gbd.ui.byLang(lang, ['Eşit sayılan kütle farkı %s kg alınır. Bu değer uygulamanın seçimidir, bir ' ...
    'standarttan gelmez.'], ['The mass difference counted as equal is %s kg. This value is a choice of the app, not ' ...
    'of a standard.']), gbd.ui.fmt(V('Δm').x, lang))};
h = preferred(hunt);
if ~isempty(h)
    c{end + 1} = gbd.ui.upperFirst(sprintf(gbd.ui.byLang(lang, ['%s diş sayılarının aralarında asal olması bir ' ...
        'kural değil, bir tercihtir.'], 'Hunting tooth counts in %s are a preference, not a rule.'), meshes(h, lang, phrase)), lang);
end
rules = hunt(strcmp({hunt.role}, 'rule'));
if ~isempty(rules)
    names = joined(gbd.ui.byLang(lang, {rules.tr}, {rules.en}), gbd.ui.byLang(lang, 've', 'and'));
    if isscalar(rules)
        text = gbd.ui.byLang(lang, ['%s kavramasında diş sayılarının aralarında asal olması bir kuraldır. Bunu diş ' ...
            'sayısı kuralları adımı sağlar.'], ['Hunting tooth counts in the %s mesh are a rule. The step of the ' ...
            'tooth-count rules enforces it.']);
    else
        text = gbd.ui.byLang(lang, ['%s kavramalarında diş sayılarının aralarında asal olması bir kuraldır. Bunu ' ...
            'diş sayısı kuralları adımı sağlar.'], ['Hunting tooth counts in the %s meshes are a rule. The step of ' ...
            'the tooth-count rules enforces it.']);
    end
    c{end + 1} = gbd.ui.upperFirst(sprintf(text, names), lang);
end
end
