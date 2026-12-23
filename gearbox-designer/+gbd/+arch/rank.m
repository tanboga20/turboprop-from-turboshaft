function [order, e, near] = rank(cands, S)
%RANK The order of the candidates of an automatic run, and its trace entry arch.select.
%   [order, e] = gbd.arch.rank(cands, S)
%   [order, e, near] = gbd.arch.rank(cands, S)
%
%   cands are the candidates of the run (res.candidates of gbd.run: code, status,
%   reason_tr, reason_en, R, ...), one per architecture of the catalog. Those with a
%   result R, whose run gave a design, are ranked by the key of their selected design,
%   R.best.key (gbd.arch.catalog): the lightest mass m_min is found; the candidates
%   within select_band of it (rgb_inputs.select_band, 0.5 kg, of gbd.arch.baseInputs(S))
%   count as equally light and come first, in the lexicographic order of
%   (1 - hunt, ratio_err, mass), the Phase 1 selection rule of the earlier project; the
%   others follow by mass (gbd.arch.select.order, which also selects the design of each
%   architecture). S holds the parameter values (gbd.params.Registry toStruct).
%   order holds the indices into cands of the ranked candidates, the first one best (1xn;
%   empty when no candidate has a result). near (1xK logical) marks the candidates within
%   select_band of the lightest.
%   e is the trace entry arch.select: for each candidate its mass m_total,<code> [kg],
%   rank,<code>, hunting h,<code> (0/1) and ratio error Δi/i,<code> = 100 ratio_err [%],
%   its size, as the select step of each architecture writes it (a dash without a result), then n_ranked, m_min and n_band; its check is
%   n_ranked >= 1. Its note lists each candidate screened out or failed in the form of
%   the run's message, one line "- <code>: <reason>" each, and says that the mass model
%   is uncalibrated. Its guide (gbd.trace.guide) reads the ranking with the numbers of
%   the candidates and says that this is the last step of the run.

in = gbd.arch.baseInputs(S);
band = in.select_band;
K = numel(cands);
m = NaN(1, K);
h = NaN(1, K);
err = NaN(1, K);
ranked = find(arrayfun(@(c) ~isempty(c.R), cands));
near = false(1, K);
order = zeros(1, 0);
if ~isempty(ranked)
    keys = arrayfun(@(c) struct('mass', c.R.best.key.mass, 'hunt', double(c.R.best.key.hunt), ...
        'ratio_err', c.R.best.key.ratio_err), cands(ranked));
    [m(ranked), h(ranked), err(ranked)] = deal([keys.mass], [keys.hunt], [keys.ratio_err]);
    [idx, near(ranked)] = gbd.arch.select.order(keys, band);
    order = ranked(idx);
end
m_min = min([m(ranked), NaN]);
place = NaN(1, K);
place(order) = 1:numel(order);
e = selectEntry(cands, S, band, m, h, err, place, near, m_min);
end

function e = selectEntry(cands, S, band, m, h, err, place, near, m_min)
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
rows = [rows; {'n_ranked', n_ranked, '–'; 'm_min', m_min, 'kg'; 'n_band', nnz(near), '–'}];
[lines_tr, lines_en] = droppedLines(cands);
inputs = gbd.trace.inTable({
    'i_target',  S.n_out_rpm / S.n_prop_rpm,  '–',   'iz: derived.ratio'
    'n_pass',    nnz(ismember({cands.status}, {'failed', 'ranked'})), '–', 'iz: arch.screen'
    'Δm',        band,                        'kg',  'varsayım: rgb_inputs.select_band'
    });
outputs = gbd.trace.outTable(rows);
checks = gbd.trace.check('n_ranked', n_ranked, '>=', 1);
G = {rankGuide(cands, inputs, outputs, checks, place, near, 'tr'), ...
    rankGuide(cands, inputs, outputs, checks, place, near, 'en')};
% the rule of the earlier project: calc/rgb_sizing/run_rgb_sizing.m, lines 113 to 124
e = gbd.trace.entry('arch.select', 'Düzen seçimi: tasarımlar hafiften ağıra', ...
    'Choice of the arrangement: the designs from light to heavy', ...
    ['m_{min} = \min_k m_{total,k},\quad K = \{k:\ m_{total,k} \le m_{min} + \Delta m\},\quad ' ...
     'k^{*} = \arg\min_{k \in K} \left(1 - h_k,\ \left|\frac{i_k}{i_{target}} - 1\right|,\ ' ...
     'm_{total,k}\right),\quad (\Delta i/i)_k = 100\left|\frac{i_k}{i_{target}} - 1\right|,\quad ' ...
     'n_{ranked} \ge 1'], ...
    inputs, outputs, ...
    ['turboprop-from-turboshaft projesinin ilk aşamadaki seçim kuralı (en hafif tasarımın 0,5 kg yakınında ' ...
     'önce aralarında asal diş sayıları, sonra oran hatası, sonra kütle), burada düzenlerin seçilen ' ...
     'tasarımlarına uygulanır'], ...
    ['Selection rule of the first phase of the turboprop-from-turboshaft project (within 0.5 kg of the lightest ' ...
     'design hunting teeth first, then the ratio error, then the mass), applied here to the selected designs of ' ...
     'the arrangements'], ...
    checks, ...
    ['Çıktı tablosunda rank satırı düzenin sırasıdır. Bütün kavramalarda diş sayıları aralarında asalsa h satırı 1, ' ...
     'değilse 0 olur. ' lines_tr], ...
    ['In the table of outputs the row rank is the place of the arrangement. The row h is 1 if the tooth counts of ' ...
     'every mesh are hunting, 0 if not. ' lines_en], G{:});
end

function g = rankGuide(cands, inputs, outputs, checks, place, near, lang)
% The guide of arch.select in lang.
item = @gbd.trace.guideItem;
V = gbd.trace.guideValues(inputs, outputs);
n = @(x) gbd.ui.fmt(x, lang);
pct = @(x) sprintf(gbd.ui.byLang(lang, '%%%s', '%s %%'), gbd.ui.fmtShort(x, lang));
band = n(V('Δm').x);
design = cell(1, 0);
for k = 1:numel(cands)
    c = cands(k).code;
    if isnan(place(k))
        design{end + 1} = notRanked(cands(k), lang); %#ok<AGROW>
        continue
    end
    if V(['h,' c]).x
        teeth = gbd.ui.byLang(lang, 'Bütün kavramalarda diş sayıları aralarında asaldır.', ...
            'The tooth counts of every mesh are hunting.');
    else
        teeth = gbd.ui.byLang(lang, 'En az bir kavramasında diş sayıları aralarında asal değildir.', ...
            'In at least one mesh the tooth counts are not hunting.');
    end
    design{end + 1} = sprintf(gbd.ui.byLang(lang, '%s %s sıradadır. Kütlesi (m_total) %s kg, oran hatası (Δi/i) %s. %s', ...
        '%s comes %s. Its mass (m_total) is %s kg, its ratio error (Δi/i) %s. %s'), c, ordinal(place(k), lang), ...
        gbd.ui.fmtShort(V(['m_total,' c]).x, lang), pct(V(['Δi/i,' c]).x), teeth); %#ok<AGROW
end
design = [design, gbd.trace.guideCalc(V, {{'Eşit hafif sayılmanın üst sınırı.', ...
    'The heaviest mass that still counts as equally light.', ...
    {'m_band', 'm_min + Δm', @(v) v('m_min') + v('Δm'), 'kg'}}}, lang)];
meaning = gbd.trace.guideChecks(checks, lang, {'n_ranked'}, 'Units', V);
first = find(place == 1, 1);
if ~isempty(first)
    meaning{end + 1} = sprintf(gbd.ui.byLang(lang, ['Sonuç olarak %s gösterilir. Eşit hafif sayılan tasarım sayısı: ' ...
        '%d.'], ['The result shown is %s. Number of designs that count as equally light: %d.']), cands(first).code, nnz(near));
    second = find(place == 2, 1);
    if ~isempty(second)
        meaning{end + 1} = why(cands, first, second, near, V, lang);
    end
end
relation = @(sep) ['m_min = min(m_total,k),  K = {k: m_total,k ≤ m_min + Δm},  k* = arg min (1 − h_k' sep ...
    '|i_k/i_target − 1|' sep 'm_total,k), k ∈ K'];
if strcmp(lang, 'tr')
    purpose = ['Bu adım, tasarım bulunan düzenleri hafiften ağıra sıralar. Her düzen sıralamaya kendi seçilen ' ...
        'tasarımıyla girer. Birinci sıradaki düzen, hesabın sonucu olarak gösterilir.'];
    method = {
        item([sprintf(['En hafif tasarımdan en çok %s kg ağır olan tasarımlar eşit hafif sayılır, çünkü kütle ' ...
            'hesabı kabadır.'], band) ' Bunların arasında önce bütün kavramalarında diş sayıları aralarında asal ' ...
            'olan gelir. Eşitlik sürerse oran hatası küçük olan, o da eşitse hafif olan öne geçer. Geri kalan ' ...
            'düzenler kütleye göre sıralanır. Formülde K eşit hafif sayılanları, k* birinci düzeni gösterir.'], relation('; '))
        ['İki dişlinin diş sayılarının 1 dışında ortak böleni yoksa bu sayılar aralarında asaldır (hunting). O ' ...
         'zaman her diş karşı dişlinin bütün dişlerine sırayla değer ve aşınma eşit dağılır.']};
    next = {['Bu, hesabın son adımıdır. Birinci düzenin tasarımı sonuç olarak gösterilir. Diğer düzenlerin hesap ' ...
        'adımları raporda ayrıca yer alır.']};
    assumptions = {
        ['Kütle, ana ölçülerden kabaca hesaplanır ve gerçek dişli kutularıyla kalibre edilmemiştir. Bu yüzden küçük ' ...
         'bir kütle farkı, bir düzenin gerçekten daha hafif olduğunu göstermez.']
        sprintf('%s kg sınırı uygulamanın seçimidir, bir standarttan gelmez.', band)
        'Bütün düzenler aynı kurallarla ve aynı varsayımlarla hesaplanır.'};
else
    purpose = ['This step lists the arrangements for which a design was found, from light to heavy. Each ' ...
        'arrangement enters the list with its own selected design. The arrangement in first place is shown as the ' ...
        'result.'];
    method = {
        item([sprintf(['Designs at most %s kg heavier than the lightest one count as equally light, because the ' ...
            'mass estimate is rough.'], band) ' Among them those with hunting tooth counts in every mesh come ' ...
            'first. If they are still equal, the smaller ratio error leads, then the lighter design. The other ' ...
            'arrangements follow by mass. In the formula K holds the equally light designs, and k* is the ' ...
            'arrangement in first place.'], relation(', '))
        ['The tooth counts of two gears are hunting if they share no divisor but 1. Each tooth then meets every ' ...
         'tooth of the other gear in turn, so the wear is even.']};
    next = {['This is the last step of the calculation. The design of the arrangement in first place is shown as ' ...
        'the result. The report also holds the calculation steps of the other arrangements.']};
    assumptions = {
        ['The mass is a rough calculation from the main dimensions and is not calibrated against real gearboxes. A ' ...
         'small mass difference therefore does not show that an arrangement is really lighter.']
        sprintf('The limit of %s kg is a choice of the app, not the value of a standard.', band)
        'All arrangements are calculated with the same rules and the same assumptions.'};
end
g = gbd.trace.guide(purpose, method, design, meaning, next, assumptions);
end


function s = why(cands, a, b, near, V, lang)
% Why candidate a is shown before candidate b, the second of the ranking, with the
% values of their keys: outside the band by mass; within it by hunting teeth, then by
% the ratio error |i/i_target − 1|, then by mass, the keys compared as the ranking
% compares them (gbd.arch.select.order: ratio_err as gbd.arch.select.ratioKey rounds it,
% and the mass of the design keys, exactly).
% The sentences name the key that decided; two values of it that print alike are said
% to print alike, the ranking comparing the unrounded ones; only keys that are equal
% throughout give the sentence that the ranking keeps their order.
n = @(x) gbd.ui.fmt(x, lang);
pct = @(x) gbd.trace.guideNumber(100 * x, lang, 'Unit', '%', 'Attach', true);
A = cands(a).code;  B = cands(b).code;
ka = cands(a).R.best.key;  kb = cands(b).R.best.key;
ma = ka.mass;  mb = kb.mass;
ea = gbd.arch.select.ratioKey(ka.ratio_err);  eb = gbd.arch.select.ratioKey(kb.ratio_err);
d = gbd.ui.fmt(abs(mb - ma), lang, 'Decimals', 2);
band = n(V('Δm').x);
if ~near(b)
    s = sprintf(gbd.ui.byLang(lang, ['En hafif tasarım %s düzenindedir. İkinci sıradaki %s (%s kg) ondan %s kg ' ...
        'ağırdır. Fark %s kg değerinden büyük olduğu için sırayı yalnız kütle belirledi.'], ['The lightest design ' ...
        'is in arrangement %s. %s comes second (%s kg) and is %s kg heavier. The difference is more than %s kg, so ' ...
        'mass alone decided the order.']), A, B, gbd.ui.fmtShort(mb, lang), d, band);
    return
end
both = sprintf(gbd.ui.byLang(lang, '%s ve %s düzenlerinin ikisi de eşit hafif sayılır. Aralarındaki kütle farkı %s kg.', ...
    '%s and %s both count as equally light. Their mass difference is %s kg.'), A, B, d);
sameTeeth = gbd.ui.byLang(lang, 'Diş sayılarının aralarında asal olması bakımından ikisi aynıdır.', ...
    'They do not differ in hunting tooth counts.');
sameRatio = gbd.ui.byLang(lang, 'Diş sayılarının aralarında asal olması ve oran hatası bakımından ikisi aynıdır.', ...
    'They do not differ in hunting tooth counts and in the ratio error.');
if V(['h,' A]).x > V(['h,' B]).x
    s = [both ' ' sprintf(gbd.ui.byLang(lang, ['Diş sayıları %s düzeninin bütün kavramalarında aralarında asaldır, ' ...
        '%s düzeninde değildir. Bu yüzden %s öne geçti.'], ['The tooth counts are hunting in every mesh of %s but ' ...
        'not of %s. %s therefore comes first.']), A, B, A)];
elseif ea ~= eb && ~strcmp(pct(ea), pct(eb))
    s = [both ' ' sameTeeth ' ' sprintf(gbd.ui.byLang(lang, ['Oran hatası %s düzeninde %s, %s düzeninde %s. Daha ' ...
        'küçük olan öne geçti.'], '%s has a ratio error of %s, %s one of %s. The smaller one comes first.'), A, pct(ea), B, pct(eb))];
elseif ea ~= eb
    s = [both ' ' sameTeeth ' ' sprintf(gbd.ui.byLang(lang, ['Oran hataları da yazılan basamaklarda aynıdır (%s). ' ...
        'Uygulama yuvarlanmamış değerleri karşılaştırır, %s düzenininki daha küçüktür.'], ['Their ratio errors are ' ...
        'the same too in the digits shown (%s). The app compares the unrounded values, and that of %s is smaller.']), ...
        pct(ea), A)];
elseif ma ~= mb && ~strcmp(n(ma), n(mb))
    s = [both ' ' sameRatio ' ' sprintf(gbd.ui.byLang(lang, 'Daha hafif olan %s öne geçti: %s kg, diğeri %s kg.', ...
        'The lighter one, %s, comes first: %s kg against %s kg.'), A, n(ma), n(mb))];
elseif ma ~= mb
    s = [both ' ' sameRatio ' ' sprintf(gbd.ui.byLang(lang, ['Kütleleri de yazılan basamaklarda aynıdır (%s kg). ' ...
        'Uygulama yuvarlanmamış değerleri karşılaştırır, %s düzenininki daha küçüktür.'], ['Their masses are the ' ...
        'same too in the digits shown (%s kg). The app compares the unrounded values, and that of %s is smaller.']), n(ma), A)];
else
    s = [both ' ' sameRatio ' ' sprintf(gbd.ui.byLang(lang, ['Kütleleri de aynıdır (%s kg). Bu yüzden düzenlerin ' ...
        'listedeki sırası korundu.'], ['Their masses are equal too (%s kg). They therefore keep the order of the ' ...
        'list of arrangements.']), n(ma))];
end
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
