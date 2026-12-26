function e = select(id, txt, src, D, group, tags, lim, sel, rows, in)
%SELECT Trace entry of the selection among the valid designs of an architecture.
%   e = gbd.arch.entries.select(id, txt, src, D, group, tags, lim, sel, rows, in)
%
%   id is the id of the entry and txt its texts (gbd.arch.entries.selectTexts). D, group and
%   lim are the designs, their groups and the limits given to gbd.arch.select.pick, and sel its
%   result: a struct with best, best_N, keep and why (and weighed, below). src is the source text of the number of
%   valid designs (the search that found them), tags names the groups in the row names (a
%   cellstr, e.g. {'N=3', 'N=4'}), rows holds the output rows that describe the selected
%   design, which the architecture words (nx3 cell: name, value, unit; NaN values when none is
%   selected) and in the sizing inputs (i_target is read).
%   Inputs: the number of valid designs, the target ratio, the pitch line speed limit of each
%   stage (v_max,k of the design keys, gbd.arch.entries.plvSource) and, for an architecture
%   with an axis offset (a key with an offset), offset_min. Outputs: n_plv and, with an offset,
%   n_offset, the designs the pitch line speed and the offset then remove (why of pick);
%   n_keep, the designs left; m_min, the lightest of them; rows; m_total of the selected
%   design; then for each group its valid designs and m_total of its lightest design (NaN
%   without one). Checks: n_keep >= 1 and, when a design is kept, m_total <= m_min.
%   When the search ended with the drawn parts of its lightest designs (sel.weighed.n above 0:
%   gbd.arch.select.weigh, D the designs it weighed) the outputs gain n_w, the number weighed,
%   m_drawn,min, the lightest of them by its drawn parts (of those whose shafts and bearings meet
%   their conditions, when one does), and m_drawn of the selected design and
%   of each group; the check is then m_drawn <= m_drawn,min, and the guide says whether the
%   order of the estimate changed.
%   The guide (gbd.trace.guide) reads the step: the limits that apply (the offset only when a
%   limit is given), the counts they leave, how much heavier the second lightest design is, the
%   lightest design of each group, and that hunting teeth and the ratio error count only as the
%   conditions they are. What the rows cannot tell comes from the architecture in txt.guide:
%     hunt    the meshes whose hunting teeth the tooth-count rules require (teeth.rules), a
%             struct array with tr and en (its name, 'birinci kademe', 'first-stage')
%     ranked  true when an automatic run compares the selected design with those of the other
%             architectures (arch.select follows); false or none when the run shows it
%     groups  (optional) the groups read in the meaning, a cellstr in the order of tags
%             ('N,1 = 3, N,2 = 5'), in place of the tag read as it stands ('N1 = 3, N2 = 5')
%     offset  (optional) the symbol of the axis offset of a design in the relations of
%             the offset limit, 'a_1' by default (the centre distance of an offset first
%             stage: a_1,k, a_1,min); 'e' gives e_k and e_min
%   With a chosen design (in.stage: gbd.arch.stage.only) the run did not search, and with the
%   lightest design over every width (in.variants) it searched before: the entry describes
%   the design and its limits (chosenSelect).
%   txt.guide adds the architecture's own items (the relations of its ratios,
%   gbd.arch.entries.ratioItems).

if isfield(in, 'stage')                     % the run built a chosen design
    e = chosenSelect(id, txt, src, D, group, tags, lim, sel, rows, in);
    return
end
keys = reshape([D.key], 1, []);
m = [keys.mass];
m_min = min([m(sel.keep), NaN]);
W = weighed(sel);
inputs = {
    'n_designs',  numel(D),          '–',   src
    'i_target',   in.i_target,       '–',   'iz: derived.ratio'
    };
v_max = keys(1).v_max;
for k = 1:numel(v_max)
    inputs(end + 1, :) = {sprintf('v_max,%d', k), v_max(k), 'm/s', gbd.arch.entries.plvSource()}; %#ok<AGROW>
end
out = {'n_plv', sel.why.plv, '–'};
offset = any(~isnan([keys.offset]));
if offset
    given = 'parametre: offset_min_mm';
    if isnan(lim.offset_min)
        given = [given ' ' gbd.ui.str('src_not_given', 'tr')];
    end
    inputs(end + 1, :) = {'offset_min', lim.offset_min, 'mm', given};
    out(end + 1, :) = {'n_offset', sel.why.offset, '–'};
end
out = [out; {
    'n_keep',    nnz(sel.keep),         '–'
    'm_min',     m_min,                 'kg'
    }; rows; {
    'm_total',   massOf(sel.best),      'kg'
    }];
if W.n > 0
    least = leastDrawn(D, W);
    out = [out; {
        'n_w',           W.n,                   '–'
        'm_drawn,min',   least,                 'kg'
        'm_drawn',       drawnOf(sel.best),     'kg'
        }];
end
for j = 1:numel(tags)
    out = [out; {    %#ok<AGROW>
        ['n_designs,' tags{j}],  nnz(group == j),            '–'
        ['m_total,' tags{j}],    massOf(sel.best_N{j}),      'kg'
        }];
    if W.n > 0
        out(end + 1, :) = {['m_drawn,' tags{j}], drawnOf(sel.best_N{j}), 'kg'}; %#ok<AGROW>
    end
end
checks = gbd.trace.check('n_keep', nnz(sel.keep), '>=', 1);
if W.n > 0
    checks = [checks; gbd.trace.check('m_drawn', drawnOf(sel.best), '<=', least)];
    txt.formula_tex = regexprep(txt.formula_tex, 'k\^\{\*\} = .*$', ...
        'k^{*} = \\arg\\min_{k \\in W} m_{drawn,k}');
elseif any(sel.keep)
    checks = [checks; gbd.trace.check('m_total', massOf(sel.best), '<=', m_min)];
end
V = gbd.trace.guideValues(inputs, out);
limited = offset && ~isnan(lim.offset_min);    % an offset limit is given and applies
own = struct('hunt', struct('tr', {}, 'en', {}), 'ranked', false, 'offset', 'a_1');
own.groups = cellfun(@(t) strrep(strrep(t, ',', ', '), '=', ' = '), tags, 'UniformOutput', false);
if isfield(txt, 'guide') && isstruct(txt.guide)
    for f = reshape(intersect(fieldnames(txt.guide), fieldnames(own)), 1, [])
        own.(f{1}) = txt.guide.(f{1});
    end
end
G = cell(1, 2);
for k = 1:2
    lang = {'tr', 'en'};
    lang = lang{k};
    base = struct('purpose', purpose(limited, lang), 'method', {method(offset, limited, own.offset, W, tags, lang)}, ...
        'design', {design(offset)}, 'meaning', {meaning(V, checks, m(sel.keep), sel, W, tags, own.groups, lang)}, ...
        'next', {next(own.ranked, lang)}, 'assumptions', {assumptions(own.hunt, W, lang)});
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

function c = purpose(limited, lang)
c = gbd.ui.byLang(lang, ['Bu adım, geçerli tasarımların en hafifini seçer. Geçerli tasarım, bütün dayanım ve ölçü ' ...
    'kontrollerini geçen tasarımdır. Önce bir kademesi çevre hızı sınırını aşan tasarımlar çıkarılır.'], ...
    ['This step selects the lightest of the valid designs. A valid design passes every strength and size check. ' ...
    'First the designs are dropped in which a stage is above its pitch line speed limit.']);
if limited
    c = [c gbd.ui.byLang(lang, ' Eksen kaçıklığı istenen en küçük değerin altında olanlar da çıkarılır.', ...
        ' Those with an axis offset below the smallest one asked for are dropped too.')];
end
end

function c = method(offset, limited, sym, W, tags, lang)
item = @gbd.trace.guideItem;
if all(strcmp(tags, 'N=1'))                         % no planets, whose number and places count
    count = gbd.ui.byLang(lang, 'Oran hatası', 'The ratio error');
    must = gbd.ui.byLang(lang, 'oran', 'the ratio');
else
    count = gbd.ui.byLang(lang, 'Planet sayısı, oran hatası', 'The planet count, the ratio error');
    must = gbd.ui.byLang(lang, 'oran, montaj, planetlerin arasındaki boşluk', ...
        'the ratio, the assembly, the gap between the planets');
end
order = [count gbd.ui.byLang(lang, ' ve diş sayılarının aralarında asal olması daha ağır bir tasarımı öne geçirmez.', ...
    ' and hunting tooth counts do not put a heavier design first.')];
[D, sets] = deal('D_v', 'D_v = {k: v_j,k ≤ v_max,j},  n_keep = |D_v|');
limits = gbd.ui.byLang(lang, ['Hiçbir kademenin çevre hızı kendi sınırını aşamaz. Çevre hızı, dişlerin birbirine ' ...
    'değdiği yerdeki hızdır. Sınırı aşan tasarımların sayısı n_plv, kalanlarınki n_keep satırındadır.'], ...
    ['No stage may run above its own pitch line speed limit. The pitch line speed is the speed at which the teeth ' ...
    'meet. The row n_plv counts the designs above the limit, the row n_keep those that remain.']);
if limited
    [ok, lo] = deal(subscript(sym, 'k'), subscript(sym, 'min'));    % a_1,k and a_1,min; e_k and e_min
    [D, sets] = deal('D_e', ['D_v = {k: v_j,k ≤ v_max,j},  D_e = {k ∈ D_v: ' ok ' ≥ ' lo '},  n_keep = |D_e|']);
    limits = [limits gbd.ui.byLang(lang, [' Sonra eksen kaçıklığına bakılır. Eksen kaçıklığı, pervane milinin ' ...
        'ekseni ile motor milinin ekseni arasındaki uzaklıktır (' ok '). Girilen en küçük değerden (' lo ') küçük ' ...
        'olanlar çıkarılır. Sayıları n_offset satırındadır.'], [' Then the axis offset is checked. The axis offset ' ...
        'is the distance between the propeller shaft axis and the engine shaft axis (' ok '). Designs below the ' ...
        'smallest value entered (' lo ') are dropped. The row n_offset counts them.'])];
elseif offset
    limits = [limits gbd.ui.byLang(lang, [' En küçük eksen kaçıklığı girilmedi. Bu yüzden eksen kaçıklığı için ' ...
        'tasarım çıkarılmaz (n_offset = 0).'], [' No smallest axis offset was entered, so no limit applies to the ' ...
        'axis offset (n_offset = 0).'])];
end
if W.n > 0
    pick = {item(gbd.ui.byLang(lang, ['Arama, tasarımları bir tahminle karşılaştırır (m_total). Tahmine göre en ' ...
        'hafif tasarımların parçaları sonra çizilir ve tartılır (m_drawn). Formülde W bu tasarımlardır, sayıları ' ...
        'n_w satırındadır.'], ['The search compares the designs by an estimate (m_total). The parts of the designs ' ...
        'lightest by the estimate are then drawn and weighed (m_drawn). In the formula W is the set of these ' ...
        'designs, and the row n_w counts them.']), ['W ⊂ ' D ',  n_w = |W|']), ...
        item([gbd.ui.byLang(lang, 'Tartılanların en hafifi seçilir. Formülde k* seçilen tasarımı gösterir. ', ...
        'The lightest of the designs weighed is selected. In the formula k* is the selected design. ') order], ...
        'k* = arg min m_drawn,k, k ∈ W')};
else
    pick = {item([gbd.ui.byLang(lang, 'Kalanların en hafifi seçilir. Formülde k* seçilen tasarımı gösterir. ', ...
        'The lightest of the rest is selected. In the formula k* is the selected design. ') order], ...
        ['k* = arg min m_k, k ∈ ' D])};
end
c = [{item(limits, sets)}, pick, {...
    gbd.ui.byLang(lang, ['Bir tasarımda bulunması gereken her şey, bir sınırı olan koşuldur. Bunlar ' must ', ' ...
    'rulmanların yeri, dayanım ve ömürdür. Diş sayıları seçilirken koşullardan birini sağlamayan tasarım bu ' ...
    'listeye hiç girmez.'], ...
    ['Everything a design must have is a condition with a limit. These are ' must ', the place of the bearings, ' ...
    'strength and life. A design that misses one of them while the tooth counts are chosen never ' ...
    'enters this list.'])}];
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
% The counts the limits leave with their numbers.
if offset
    keep = {'n_keep', 'n_designs − n_plv − n_offset', @(v) v('n_designs') - v('n_plv') - v('n_offset')};
else
    keep = {'n_keep', 'n_designs − n_plv', @(v) v('n_designs') - v('n_plv')};
end
d = {{'Kalan tasarımlar.', 'The designs left.', keep}};
end

function c = meaning(V, checks, m, sel, W, tags, labels, lang)
c = gbd.trace.guideChecks(checks, lang, {'n_keep'}, 'Units', V);
if isempty(sel.best) || isempty(m)
    c{end + 1} = gbd.ui.byLang(lang, ['Geçerli tasarımların hiçbiri bu sınırların hepsinden geçmiyor. Önceki ' ...
        'adımlar, son tasarımları da çıkaran sınıra takılan en hafif tasarımı gösterir.'], ['None of the valid ' ...
        'designs passes all of these limits. The steps before show the lightest design stopped by the limit that ' ...
        'dropped the last of them.']);
    return
end
s = lightest(W, gbd.arch.massOf(sel.best), lang);
m = sort(m);
mass = 'm_total,';
if W.n > 0
    mass = 'm_drawn,';
    s = [s ' ' weighing(W, sel.best, lang)];
elseif numel(m) > 1
    s = [s ' ' sprintf(gbd.ui.byLang(lang, 'Ondan sonraki en hafif tasarım %s kg daha ağırdır.', ...
        'The next lightest design is %s kg heavier.'), gbd.ui.fmt(m(2) - m(1), lang, 'Decimals', 2))];
end
if W.n == 0 && W.undrawn > 0
    s = [s ' ' gbd.ui.byLang(lang, 'Bu, aramanın tahminidir: uygulama bu tasarımın parçalarını çizemedi.', ...
        'This is the estimate of the search: the app could not draw the parts of this design.')];
end
c{end + 1} = s;
groups = cell(1, 0);
for k = 1:numel(tags)
    name = [mass tags{k}];
    if isKey(V, name) && ~isnan(V(name).x)         % the group as labels reads it ('N = 3')
        groups{end + 1} = sprintf(gbd.ui.byLang(lang, '%s için %s kg', '%s: %s kg'), labels{k}, ...
            gbd.ui.fmt(V(name).x, lang)); %#ok<AGROW>
    end
end
if numel(groups) > 1
    c{end + 1} = sprintf(gbd.ui.byLang(lang, 'Her grubun en hafif tasarımı da bellidir: %s.', ...
        'The lightest design of each group is known too: %s.'), strjoin(groups, '; '));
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

function c = assumptions(hunt, W, lang)
c = {gbd.ui.byLang(lang, 'Kütleler arama tahminidir. Uygulama seçilen tasarımın çizilen parçalarını ayrıca tartar.', ...
    'The masses are the estimate of the search. The app also weighs the drawn parts of the selected design.')};
if W.n > 0
    c = {gbd.ui.byLang(lang, ['Uygulama önce tahmini en küçük tasarımın millerini boyutlandırır, parçalarını çizer ' ...
        've tartar. Mili ya da rulmanı bir koşulu sağlamayan tasarım, daha hafif olsa da sağlayanların arkasında ' ...
        'kalır.'], ['The app starts with the design of the smallest estimate. It sizes the shafts, draws the parts ' ...
        'and weighs them. Designs whose shafts or bearings fail a condition come last, even if they are lighter.'])};
    if ~isempty(W.proof)
        c{end + 1} = gbd.ui.str('proof_assume_order', lang);
        c{end + 1} = gbd.ui.str('proof_assume_share', lang);
    end
end
if isempty(hunt)
    c{end + 1} = gbd.ui.byLang(lang, ['Diş sayılarının aralarında asal olması istenmez, bilgi olarak yazılır. ' ...
        'Aralarında asal değillerse aynı dişler daha sık karşılaşır ve aşınma daha az dağılır.'], ['Hunting tooth ' ...
        'counts are not required, only stated. Without them the same teeth meet more often, and the wear spreads less.']);
    return
end
names = strjoin(gbd.ui.byLang(lang, {hunt.tr}, {hunt.en}), gbd.ui.byLang(lang, ' ve ', ' and '));
c{end + 1} = gbd.ui.upperFirst(sprintf(gbd.ui.byLang(lang, ['%s kavramasında diş sayılarının aralarında asal olması ' ...
    'bir koşuldur. Bunu diş sayısı kuralları adımı sağlar. Diğer kavramalarda yalnızca bilgi olarak yazılır.'], ...
    ['hunting tooth counts in the %s mesh are a condition. The step of the tooth-count rules enforces it. For other ' ...
    'meshes they are only stated.']), names), lang);
end
