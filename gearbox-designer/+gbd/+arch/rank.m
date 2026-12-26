function [order, e] = rank(cands, S, shown)
%RANK The order of the candidates of an automatic run, and its trace entry arch.select.
%   [order, e] = gbd.arch.rank(cands, S)
%   [order, e] = gbd.arch.rank(cands, S, shown)
%
%   cands are the candidates of the run (res.candidates of gbd.run: code, status,
%   reason_tr, reason_en, R, ...), one per architecture of the catalog. Those with a
%   result R, whose run gave a design, are ranked by the mass of the drawn parts of their
%   selected design (gbd.arch.massOf): the lightest first. A design whose shafts could not be sized
%   for every condition (R.sized.holds, gbd.size.shafts) comes after all that hold. Only designs of
%   exactly the same mass are ordered by the ratio error (gbd.arch.select.order, which also selects
%   the design of each architecture). S holds
%   the parameter values (gbd.params.Registry toStruct).
%   order holds the indices into cands of the ranked candidates, the first one best (1xn;
%   empty when no candidate has a result).
%   shown is given when the designs are settled at their temperatures (gbd.size.settle): the code of the
%   arrangement whose design is shown. It is the first, and e says that the masses are those at the temperatures.
%   e is the trace entry arch.select: for each candidate its mass m_total,<code> [kg],
%   rank,<code>, hunting h,<code> (0/1) and ratio error Δi/i,<code> = 100 ratio_err [%],
%   as the select step of each architecture writes it (a dash without a result), then
%   n_ranked and m_min; its check is n_ranked >= 1. Its note lists each candidate
%   screened out or failed in the form of the run's message, one line "- <code>:
%   <reason>" each. Its guide (gbd.trace.guide) reads the ranking with the numbers of
%   the candidates and says that this is the last step of the run.

K = numel(cands);
m = NaN(1, K);
h = NaN(1, K);
err = NaN(1, K);
ranked = find(arrayfun(@(c) ~isempty(c.R), cands));
holds = arrayfun(@(c) isempty(c.R) || ~isfield(c.R, 'sized') || ~isfield(c.R.sized, 'holds') || c.R.sized.holds, cands);
holds = reshape(holds, 1, []);
order = zeros(1, 0);
if ~isempty(ranked)
    keys = arrayfun(@(c) struct('mass', gbd.arch.massOf(c.R.best), 'hunt', double(c.R.best.key.hunt), ...
        'ratio_err', c.R.best.key.ratio_err), cands(ranked));
    [m(ranked), h(ranked), err(ranked)] = deal([keys.mass], [keys.hunt], [keys.ratio_err]);
    order = ranked(gbd.arch.select.order(keys));
    order = [order(holds(order)), order(~holds(order))];
end
hot = nargin > 2;
if hot
    first = strcmp({cands(order).code}, shown);
    order = [order(first), order(~first)];
end
place = NaN(1, K);
place(order) = 1:numel(order);
e = selectEntry(cands, S, m, h, err, place, holds, hot);
end

function e = selectEntry(cands, S, m, h, err, place, holds, hot)
rows = cell(0, 3);
for k = 1:numel(cands)
    c = cands(k).code;
    rows = [rows; {    %#ok<AGROW>
        ['m_total,' c],  m(k),          'kg'
        ['rank,' c],     place(k),      '–'
        ['h,' c],        h(k),          '–'
        ['Δi/i,' c],     100 * err(k),  '%'
        }];
end
n_ranked = nnz(~isnan(place));
rows = [rows; {'n_ranked', n_ranked, '–'; 'm_min', min([m(~isnan(place)), NaN]), 'kg'}];
[lines_tr, lines_en] = droppedLines(cands);
inputs = gbd.trace.inTable({
    'i_target',  S.n_out_rpm / S.n_prop_rpm,  '–',   'iz: derived.ratio'
    'n_pass',    nnz(ismember({cands.status}, {'failed', 'ranked'})), '–', 'iz: arch.screen'
    });
outputs = gbd.trace.outTable(rows);
checks = gbd.trace.check('n_ranked', n_ranked, '>=', 1);
G = cellfun(@(lang) rankGuide(cands, inputs, outputs, checks, place, holds, hot, lang), {'tr', 'en'}, 'UniformOutput', false);
e = gbd.trace.entry('arch.select', 'Düzen seçimi: tasarımlar hafiften ağıra', ...
    'Choice of the arrangement: the designs from light to heavy', ...
    ['m_{min} = \min_k m_{total,k},\quad k^{*} = \arg\min_k m_{total,k},\quad ' ...
     '(\Delta i/i)_k = 100\left|\frac{i_k}{i_{target}} - 1\right|,\quad n_{ranked} \ge 1'], ...
    inputs, outputs, ...
    'Bu uygulamanın kuralı: mil ve rulman koşullarını sağlayan tasarımların en hafifi seçilir', ...
    'Rule of this app: the lightest of the designs that meet the conditions of shafts and bearings is selected', ...
    checks, ...
    ['Çıktı tablosunda rank satırı düzenin sırasıdır. Bütün kavramalarda diş sayıları aralarında asalsa h satırı 1, ' ...
     'değilse 0 olur. ' lines_tr], ...
    ['In the table of outputs the row rank is the place of the arrangement. The row h is 1 if the tooth counts of ' ...
     'every mesh are hunting, 0 if not. ' lines_en], G{:});
end

function g = rankGuide(cands, inputs, outputs, checks, place, holds, hot, lang)
% The guide of arch.select in lang. hot tells that the designs are settled at their temperatures.
item = @gbd.trace.guideItem;
V = gbd.trace.guideValues(inputs, outputs);
design = cell(1, 0);
for k = [find(~isnan(place)), find(isnan(place))]
    c = cands(k).code;
    if isnan(place(k))
        design{end + 1} = notRanked(cands(k), lang); %#ok<AGROW>
    else
        design{end + 1} = sprintf(gbd.ui.byLang(lang, '%s %s sıradadır. Kütlesi (m_total) %s kg.', ...
            '%s comes %s. Its mass (m_total) is %s kg.'), c, ordinal(place(k), lang), ...
            gbd.ui.fmtShort(V(['m_total,' c]).x, lang)); %#ok<AGROW>
    end
end
meaning = gbd.trace.guideChecks(checks, lang, {'n_ranked'}, 'Units', V);
first = find(place == 1, 1);
late = find(~isnan(place) & ~holds);
if ~isempty(first)
    if holds(first) && ~isempty(late)
        meaning{end + 1} = sprintf(gbd.ui.byLang(lang, ...
            ['Sonuç olarak %s gösterilir, çünkü mil ve rulman koşullarını sağlayan en hafif tasarım bu ' ...
             'düzendedir. Şu düzenlerin tasarımı bunlardan birini sağlamadığı için arkada kalır: %s.'], ...
            ['The result shown is %s, because the lightest design that meets the conditions of shafts and ' ...
             'bearings is in this arrangement. The designs of these arrangements fail one of them and therefore ' ...
             'come after it: %s.']), ...
            cands(first).code, strjoin({cands(late).code}, ', '));
    elseif any(~isnan(place) & holds) && ~holds(first)
        meaning{end + 1} = sprintf(gbd.ui.byLang(lang, ['Sonuç olarak %s gösterilir. Tasarımı mil ve rulman ' ...
            'koşullarının hepsini sağlamıyor. Sağlanmayan koşulu kontroller gösterir.'], ...
            ['The result shown is %s. Its design does not meet all conditions of shafts and bearings. The checks ' ...
             'show the condition that is not met.']), cands(first).code);
    else
        meaning{end + 1} = sprintf(gbd.ui.byLang(lang, ...
            'Sonuç olarak %s gösterilir, çünkü en hafif tasarım bu düzendedir.', ...
            'The result shown is %s, because the lightest design is in this arrangement.'), cands(first).code);
        if ~holds(first)
            meaning{end + 1} = gbd.ui.byLang(lang, ['Hiçbir düzenin tasarımı mil ve rulman ' ...
                'koşullarının hepsini sağlamıyor. Sağlanmayan koşulu kontroller gösterir.'], ['No arrangement has a design that meets all ' ...
                'conditions of shafts and bearings. The checks ' ...
                'show the condition that is not met.']);
        end
    end
    second = find(place == 2, 1);
    if ~isempty(second) && holds(first) == holds(second)
        [ma, mb] = deal(gbd.arch.massOf(cands(first).R.best), gbd.arch.massOf(cands(second).R.best));
        meaning{end + 1} = sprintf(gbd.ui.byLang(lang, 'İkinci sıradaki %s ondan %s kg daha ağırdır (%s kg).', ...
            '%s comes second and is %s kg heavier (%s kg).'), cands(second).code, ...
            gbd.ui.fmt(mb - ma, lang, 'Decimals', 2), gbd.ui.fmtShort(mb, lang));
    end
end
if strcmp(lang, 'tr')
    purpose = ['Bu adım, tasarım bulunan düzenleri hafiften ağıra sıralar. Her düzen sıralamaya kendi en hafif ' ...
        'tasarımıyla girer. Birinci sıradaki düzen, hesabın sonucu olarak gösterilir.'];
    method = {item(['Sırayı yalnız kütle belirler. Formülde k* birinci düzeni gösterir. Oran, montaj, dayanım ve ' ...
        'ömür ' ...
        'burada yeniden tartılmaz, çünkü arama bu koşullara her tasarımda zaten bakmıştır. Son ' ...
        'kontroller ayrıca yapılır.'], ...
            'k* = arg min m_total,k')};
    if hot
        method{end + 1} = item(['Bu kütleler çalışma sıcaklıklarıyla hesaplandı. Isınan bir rulman kalın bir mil ' ...
            'isteyebilir. Bu yüzden kütleler ve sıra, aramanın bulduğundan farklı olabilir.']);
    end
    next = {['Bu, hesabın son adımıdır. Birinci düzenin tasarımı sonuç olarak gösterilir. Diğer düzenlerin hesap ' ...
        'adımları raporda ayrıca yer alır.']};
    assumptions = {
        ['Kütleler çizilen parçalarındır. Aksesuar tahrikleri, yağ sistemi, keçeler ve sensörler bu kütlelerde ' ...
         'yoktur.']
        'Bütün düzenler aynı kurallarla ve aynı varsayımlarla hesaplanır.'};
else
    purpose = ['This step lists the arrangements for which a design was found, from light to heavy. Each ' ...
        'arrangement enters the list with its own lightest design. The arrangement in first place is shown as the ' ...
        'result.'];
    method = {item(['Mass alone decides the order. In the formula k* is the arrangement in first place. The ratio, ' ...
        'the assembly, strength and life are not weighed again here, because the search has already looked at them for ' ...
        'every design. The final checks are made separately.'], 'k* = arg min m_total,k')};
    if hot
        method{end + 1} = item(['These masses were calculated with the running temperatures. A bearing that gets warm ' ...
            'may need a thicker shaft. The masses and the order can therefore differ from those of the search.']);
    end
    next = {['This is the last step of the calculation. The design of the arrangement in first place is shown as ' ...
        'the result. The report also holds the calculation steps of the other arrangements.']};
    assumptions = {
        ['The masses are those of the drawn parts. The accessory drives, the oil system, the seals and the ' ...
         'sensors are not in them.']
        'All arrangements are calculated with the same rules and the same assumptions.'};
end
g = gbd.trace.guide(purpose, method, design, meaning, next, assumptions);
end

function [tr, en] = droppedLines(cands)
% The candidates screened out or failed, one line "- <code>: <reason>" each, after a head.
c = cands(~cellfun(@isempty, {cands.reason_tr}));
if isempty(c)
    tr = 'Sıralanmayan düzen yoktur.';
    en = 'No arrangement is left without a place.';
    return
end
tr = strjoin([{'Sıralanmayan düzenler ve nedenleri:'}, arrayfun(@(x) sprintf('- %s: %s', x.code, gbd.arch.reasonText(x, 'tr')), ...
    c, 'UniformOutput', false)], newline);
en = strjoin([{'Arrangements without a place, and why:'}, arrayfun(@(x) sprintf('- %s: %s', x.code, ...
    gbd.arch.reasonText(x, 'en')), c, 'UniformOutput', false)], newline);
end

function s = ordinal(k, lang)
% The place k in words: 'birinci', 'first'; from the sixth on as a number.
words = gbd.ui.byLang(lang, {'birinci', 'ikinci', 'üçüncü', 'dördüncü', 'beşinci'}, ...
    {'first', 'second', 'third', 'fourth', 'fifth'});
if k <= numel(words)
    s = words{k};
else
    s = sprintf(gbd.ui.byLang(lang, '%d.', 'number %d'), k);
end
end

function s = notRanked(c, lang)
% Why the candidate c has no place in the list: its state in a sentence; the note of the
% entry gives its reason.
switch c.status
    case 'screened'
        s = gbd.ui.byLang(lang, '%s sıralanmadı, çünkü bu motora uymuyor.', ['%s has no place, because it does not ' ...
            'suit this engine.']);
    case 'failed'
        s = gbd.ui.byLang(lang, '%s sıralanmadı, çünkü bu düzende geçerli tasarım bulunamadı.', ...
            '%s has no place, because no valid design was found in this arrangement.');
    otherwise
        s = gbd.ui.byLang(lang, '%s sıralanmadı, çünkü hesaplanmadı.', '%s has no place, because it was not calculated.');
end
s = sprintf(s, c.code);
end
