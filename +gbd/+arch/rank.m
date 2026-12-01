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
%   rank,<code>, hunting h,<code> (0/1) and ratio error Δi/i,<code> = 100 ratio_err [%]
%   (a dash without a result), then n_ranked, m_min and n_band; its check is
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
e = gbd.trace.entry('arch.select', 'Mimari seçimi: sıralanan adaylar', ...
    'Architecture selection: ranked candidates', ...
    ['m_{min} = \min_k m_{total,k},\quad K = \{k:\ m_{total,k} \le m_{min} + \Delta m\},\quad ' ...
     'k^{*} = \arg\min_{k \in K} \left(1 - h_k,\ \left|\frac{i_k}{i_{target}} - 1\right|,\ ' ...
     'm_{total,k}\right),\quad (\Delta i/i)_k = 100\left|\frac{i_k}{i_{target}} - 1\right|,\quad ' ...
     'n_{ranked} \ge 1'], ...
    inputs, outputs, ...
    ['turboprop-from-turboshaft calc/rgb_sizing/run_rgb_sizing.m:113-124 (Faz 1 seçim kuralı: ' ...
     'en hafif tasarımın 0,5 kg yakınında önce hunting, sonra oran hatası, sonra kütle, ' ...
     'burada mimarilerin seçilen tasarımlarına uygulanır); gbd.arch.catalog (mimari koşusu ' ...
     've tasarım anahtarı)'], ...
    ['turboprop-from-turboshaft calc/rgb_sizing/run_rgb_sizing.m:113-124 (Phase 1 selection ' ...
     'rule: within 0.5 kg of the lightest design hunting teeth first, then the ratio error, ' ...
     'then the mass, applied here to the selected designs of the architectures); ' ...
     'gbd.arch.catalog (architecture run and design key)'], ...
    checks, ...
    ['Adaylar seçilen tasarımlarının anahtarıyla sıralanır (her mimarinin select adımı): ' ...
     'm_total,k kütlesi, h_k bütün temaslarda hunting (1 evet, 0 hayır), i_k oranı. En hafif ' ...
     'kütle m_min''in Δm yakınındakiler (K) eşit hafif sayılır ve önce gelir; aralarında ' ...
     'sözlük sırasıyla önce hunting olan, sonra oran hatası küçük olan, sonra hafif olan; ' ...
     'öbürleri kütleye göre izler. rank,k sıradır, k* birincidir ve gösterilir. Kütle modeli ' ...
     'kabadır ve kalibre edilmemiştir (çekirdek kütle ve kaba gövde): mimariler arasındaki ' ...
     'küçük bir kütle farkı kesin bir üstünlük değildir. ' lines_tr], ...
    ['The candidates are ranked by the key of their selected designs (the select step of each ' ...
     'architecture): the mass m_total,k, hunting teeth in every mesh h_k (1 yes, 0 no) and ' ...
     'the ratio i_k. Those within Δm of the lightest mass m_min (K) count as equally light ' ...
     'and come first, in lexicographic order hunting teeth first, then the smaller ratio ' ...
     'error, then the lower mass; the others follow by mass. rank,k is the place, k* the ' ...
     'first, which is shown. The mass model is rough and uncalibrated (core mass and a rough ' ...
     'housing): a small mass difference between architectures is no sure advantage. ' lines_en], G{:});
end

function g = rankGuide(cands, inputs, outputs, checks, place, near, lang)
% The guide of arch.select in lang.
tr = strcmp(lang, 'tr');
V = gbd.trace.guideValues(inputs, outputs);
n = @(x) gbd.ui.fmt(x, lang);
design = cell(1, 0);
pct = @(x) gbd.trace.guideNumber(x, lang, 'Unit', '%', 'Attach', true);
for k = 1:numel(cands)
    c = cands(k).code;
    if isnan(place(k))
        design{end + 1} = sprintf(gbd.ui.byLang(lang, '%s: sıralanmadı (tasarım vermedi ya da elendi).', ...
            '%s: not ranked (gave no design or was screened out).'), c); %#ok<AGROW>
        continue
    end
    yes = {gbd.ui.byLang(lang, 'yok', 'no'), gbd.ui.byLang(lang, 'var', 'yes')};
    design{end + 1} = sprintf(gbd.ui.byLang(lang, '%s: m_total = %s kg, hunting %s, Δi/i = %s; sıra %d.', ...
        '%s: m_total = %s kg, hunting teeth %s, Δi/i = %s; rank %d.'), c, n(V(['m_total,' c]).x), ...
        yes{1 + V(['h,' c]).x}, pct(V(['Δi/i,' c]).x), place(k)); %#ok<AGROW>
end
design = [design, gbd.trace.guideCalc(V, {{'Eşit hafif sayılan bandın üstü.', ...
    'The top of the band of equally light candidates.', ...
    {'m_band', 'm_min + Δm', @(v) v('m_min') + v('Δm'), 'kg'}}}, lang)];
meaning = gbd.trace.guideChecks(checks, lang, {'n_ranked'}, 'Units', V);
first = find(place == 1, 1);
if ~isempty(first)
    code = cands(first).code;
    k = nnz(near);
    if tr
        meaning{end + 1} = sprintf(['Gösterilen mimari: %s. Bant içinde %d aday var; bant içindekiler ' ...
            'arasında önce bütün kavramalarında hunting diş olan, sonra oran hatası küçük olan, sonra hafif ' ...
            'olan öne geçer.'], code, k);
    else
        meaning{end + 1} = sprintf(['The architecture shown is %s. %d %s within the band; among them ' ...
            'hunting teeth in every mesh come first, then the smaller ratio error, then the lower mass.'], ...
            code, k, plural(k, 'candidate lies', 'candidates lie'));
    end
    second = find(place == 2, 1);
    if ~isempty(second)
        meaning{end + 1} = why(cands, first, second, near, V, lang);
    end
end
if tr
    purpose = ['Bu adım otomatik koşuda tasarım veren mimarileri sıralar ve birinciyi gösterir: her ' ...
        'mimarinin kendi seçtiği tasarım, kütlesi, hunting dişi ve oran hatasıyla karşılaştırılır.'];
    method = {['En hafif kütlenin Δm yakınındakiler eşit hafif sayılır ve önce gelir; aralarında değerler ' ...
        'sözlük sırasıyla karşılaştırılır (turboprop-from-turboshaft, Faz 1 seçim kuralı), öbürleri ' ...
        'kütleye göre izler:' newline ...
        'm_min = min(m_total,k),  K = {k: m_total,k ≤ m_min + Δm},  k* = arg min (1 − h_k; ' ...
        '|i_k/i_target − 1|; m_total,k), k ∈ K']};
    next = {['Bu, koşunun son adımıdır: birinci gelen mimarinin tasarımı gösterilir; öbür adayların hesap ' ...
        'izleri raporda ayrıca yer alır.']};
    assumptions = {
        ['Kütle modeli kabadır ve kalibre edilmemiştir; mimariler arasındaki küçük bir kütle farkı kesin ' ...
         'bir üstünlük değildir.']
        ['Mimariler aynı kurallarla ve aynı varsayımlarla karşılaştırılır; her biri kendi seçtiği ' ...
         'tasarımıyla girer.']};
else
    purpose = ['In an automatic run this step ranks the architectures that gave a design and shows the ' ...
        'first: the design each architecture selected is compared by its mass, hunting teeth and ratio ' ...
        'error.'];
    method = {['Those within Δm of the lightest mass count as equally light and come first; among them ' ...
        'the values are compared in lexicographic order (turboprop-from-turboshaft, Phase 1 selection ' ...
        'rule), and the others follow by mass:' newline ...
        'm_min = min(m_total,k),  K = {k: m_total,k ≤ m_min + Δm},  k* = arg min (1 − h_k, ' ...
        '|i_k/i_target − 1|, m_total,k), k ∈ K']};
    next = {['This is the last step of the run: the design of the first architecture is shown; the ' ...
        'calculation traces of the other candidates stand in the report.']};
    assumptions = {
        ['The mass model is rough and uncalibrated; a small mass difference between architectures is no ' ...
         'sure advantage.']
        ['The architectures are compared by the same rules and assumptions; each enters with the design ' ...
         'it selected.']};
end
g = gbd.trace.guide(purpose, method, design, meaning, next, assumptions);
end


function s = plural(k, one, many)
% The English words for a count k: one for 1, many otherwise.
if k == 1
    s = one;
else
    s = many;
end
end

function s = why(cands, a, b, near, V, lang)
% Why candidate a is shown before candidate b, the second of the ranking, with the
% values of their keys: outside the band by mass; within it by hunting teeth, then by
% the ratio error |i/i_target − 1|, then by mass. Two ratio errors that print alike are
% not called different: the mass decides the sentence, or, when the mass does not favour
% a, the sentence says that the ranking compared the unrounded errors.
n = @(x) gbd.ui.fmt(x, lang);
pct = @(x) gbd.trace.guideNumber(x, lang, 'Unit', '%', 'Attach', true);
A = cands(a).code;  B = cands(b).code;
ma = V(['m_total,' A]).x;  mb = V(['m_total,' B]).x;
d = gbd.ui.fmt(abs(mb - ma), lang, 'Decimals', 2);
tr = strcmp(lang, 'tr');
ea = abs(V(['Δi/i,' A]).x);  eb = abs(V(['Δi/i,' B]).x);   % |i/i_target − 1|, as the ranking compares
same = ea == eb || strcmp(pct(ea), pct(eb));              % equal, or equal as printed
if ~near(b) && tr
    s = sprintf(['%s, sonraki adaydan %s kg hafiftir (%s: %s kg); sonraki aday bandın dışındadır ve bant ' ...
        'dışındaki adaylar kütleye göre sıralanır.'], A, d, B, n(mb));
elseif ~near(b)
    s = sprintf(['%s is %s kg lighter than the next candidate %s (%s kg), which lies outside the band: the ' ...
        'candidates outside it are ranked by mass.'], A, d, B, n(mb));
elseif V(['h,' A]).x > V(['h,' B]).x && tr
    s = sprintf(['İki aday da bant içindedir (%s ve %s); bütün kavramalarda hunting diş %s adayında vardır, ' ...
        '%s adayında yoktur, bu yüzden %s öne geçer (kütle farkı %s kg).'], A, B, A, B, A, d);
elseif V(['h,' A]).x > V(['h,' B]).x
    s = sprintf(['%s and %s are both within the band; %s has hunting teeth in every mesh and %s has not, ' ...
        'so %s comes first (a mass difference of %s kg).'], A, B, A, B, A, d);
elseif ~same && tr
    s = sprintf(['İki aday da bant içindedir (%s ve %s) ve hunting dişleri aynıdır; oran hatası %s adayında ' ...
        'daha küçüktür: %s yerine %s.'], A, B, A, pct(eb), pct(ea));
elseif ~same
    s = sprintf(['%s and %s are both within the band with the same hunting teeth; the ratio error of %s is ' ...
        'smaller: %s instead of %s.'], A, B, A, pct(ea), pct(eb));
elseif ma < mb && tr
    s = sprintf(['İki aday da bant içindedir (%s ve %s), hunting dişleri ve oran hataları aynıdır; %s adayı ' ...
        'daha hafiftir (%s kg yerine %s kg).'], A, B, A, n(mb), n(ma));
elseif ma < mb
    s = sprintf(['%s and %s are both within the band with the same hunting teeth and ratio error; %s is ' ...
        'lighter (%s kg instead of %s kg).'], A, B, A, n(ma), n(mb));
elseif ea == eb
    s = sprintf(gbd.ui.byLang(lang, ['İki aday da bant içindedir (%s ve %s); hunting dişleri, oran hataları ve ' ...
        'kütleleri aynıdır (%s kg); sıralama onları bu sırada tutar.'], ['%s and %s are both within the band ' ...
        'with the same hunting teeth, ratio error and mass (%s kg); the ranking keeps them in this order.']), ...
        A, B, n(ma));
else
    s = sprintf(gbd.ui.byLang(lang, ['İki aday da bant içindedir (%s ve %s) ve hunting dişleri aynıdır; oran ' ...
        'hataları yazılan basamaklarda aynıdır (%s); sıralama yuvarlanmamış değerleri karşılaştırır, %s adayınınki ' ...
        'daha küçüktür.'], ['%s and %s are both within the band with the same hunting teeth and, to the printed ' ...
        'digits, the same ratio error (%s); the ranking compares the unrounded values, and that of %s is ' ...
        'smaller.']), A, B, pct(ea), A);
end
end

function [tr, en] = droppedLines(cands)
% The candidates screened out or failed, one line "- <code>: <reason>" each, after a head.
c = cands(~cellfun(@isempty, {cands.reason_tr}));
if isempty(c)
    tr = 'Elenen ve düşen aday yok.';
    en = 'No candidate was screened out or failed.';
    return
end
tr = strjoin([{'Elenen ve düşen adaylar:'}, arrayfun(@(x) sprintf('- %s: %s', x.code, x.reason_tr), ...
    c, 'UniformOutput', false)], newline);
en = strjoin([{'Screened out and failed candidates:'}, arrayfun(@(x) sprintf('- %s: %s', x.code, ...
    x.reason_en), c, 'UniformOutput', false)], newline);
end
