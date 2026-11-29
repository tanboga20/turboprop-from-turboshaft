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
%   is uncalibrated.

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
e = gbd.trace.entry('arch.select', 'Mimari seçimi: sıralanan adaylar', ...
    'Architecture selection: ranked candidates', ...
    ['m_{min} = \min_k m_{total,k},\quad K = \{k:\ m_{total,k} \le m_{min} + \Delta m\},\quad ' ...
     'k^{*} = \arg\min_{k \in K} \left(1 - h_k,\ \left|\frac{i_k}{i_{target}} - 1\right|,\ ' ...
     'm_{total,k}\right),\quad (\Delta i/i)_k = 100\left|\frac{i_k}{i_{target}} - 1\right|,\quad ' ...
     'n_{ranked} \ge 1'], ...
    gbd.trace.inTable({
        'i_target',  S.n_out_rpm / S.n_prop_rpm,  '–',   'iz: derived.ratio'
        'n_pass',    nnz(ismember({cands.status}, {'failed', 'ranked'})), '–', 'iz: arch.screen'
        'Δm',        band,                        'kg',  'varsayım: rgb_inputs.select_band'
        }), ...
    gbd.trace.outTable(rows), ...
    ['turboprop-from-turboshaft calc/rgb_sizing/run_rgb_sizing.m:113-124 (Faz 1 seçim kuralı: ' ...
     'en hafif tasarımın 0,5 kg yakınında önce hunting, sonra oran hatası, sonra kütle, ' ...
     'burada mimarilerin seçilen tasarımlarına uygulanır); gbd.arch.catalog (mimari koşusu ' ...
     've tasarım anahtarı)'], ...
    ['turboprop-from-turboshaft calc/rgb_sizing/run_rgb_sizing.m:113-124 (Phase 1 selection ' ...
     'rule: within 0.5 kg of the lightest design hunting teeth first, then the ratio error, ' ...
     'then the mass, applied here to the selected designs of the architectures); ' ...
     'gbd.arch.catalog (architecture run and design key)'], ...
    gbd.trace.check('n_ranked', n_ranked, '>=', 1), ...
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
     'housing): a small mass difference between architectures is no sure advantage. ' lines_en]);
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
