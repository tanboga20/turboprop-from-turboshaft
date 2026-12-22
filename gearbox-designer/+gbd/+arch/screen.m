function [V, e] = screen(S, C)
%SCREEN Architecture screening: which architectures of a catalog a design may take.
%   [V, e] = gbd.arch.screen(S, C)
%
%   S holds the parameter values with the parameter ids as field names
%   (gbd.params.Registry toStruct). The screening reads the speeds n_out_rpm and
%   n_prop_rpm, from which the target ratio is i_target = n_out_rpm/n_prop_rpm (as
%   gbd.arch.baseInputs), axis_layout, prop_rotation, architecture, stage1_tooth when a
%   stage of the catalog takes its tooth from it and, when an architecture of the catalog
%   has a planetary stage, planet_counts. C is the catalog (gbd.arch.catalog, or the
%   stand-ins of the tests). Each architecture k of C is screened by three rules and by
%   the request:
%     axis_ok    axis_layout is 'any' or the propeller axis of k
%     rot_ok     prop_rotation is 'any' or the direction of rotation of k
%     ratio_ok   i_target lies in the ratio window of k, window(1) <= i_target <= window(2)
%     forced_ok  architecture is 'auto' (an automatic run: every architecture may pass)
%                or the code of k (a forced run: only that one may)
%     pass       all four: k is a candidate of the run
%   V is a 1xK struct array in catalog order with the fields code, pass, axis_ok, rot_ok,
%   ratio_ok, forced_ok (logical), window and reason_tr, reason_en: why k does not pass,
%   '' when it does. A forced run names only the request ("Bu düzen hesaplanmadı, çünkü yalnız
%   seçilen düzen istendi (Dişli düzeni = M1 · kaçık birinci kademe + planet)."); otherwise each failed
%   rule in turn, a sentence or two each: what k is against the input ("Bu düzende pervane
%   ekseni motor ekseninden kaçıktır. Şu seçim buna uymuyor: Pervane ekseninin yeri = Eş
%   eksenli (motorla aynı eksende).") and the target ratio against the window ("Gereken
%   dişli oranı 12,94. Bu düzen yalnız 2,000 – 8,000 aralığındaki oranları verebilir.": the ratio with two decimals,
%   the window with three rounded inward, its lower end up and its upper end down, as
%   the guide writes it), the two languages with the same numbers, each in its number
%   format (gbd.ui.fmt). An input is named as the window names it, never by its id: its
%   label (gbd.params.definitions) and its value by the name of its choice (the
%   dictionary row choice_<id>_<value>; an architecture by gbd.arch.genericName, a code
%   without a short name by the code alone), so the reasons read the same in the
%   window, the report and the trace.
%   e is the trace entry arch.screen: its inputs are i_target, the three parameters and,
%   for each stage type of the catalog's architectures (stages of gbd.arch.catalog), its
%   published ratio limits with their source, then planet_counts with the limit of the
%   planet count when a planetary stage is among them (a catalog without stages has none
%   of these rows). A stage whose tooth an input chooses (tooth 'input': the first stage
%   of M1) counts as the type stage1_tooth asks for, with the limits and source of that
%   type (the stage types of gbd.arch.catalog). Its outputs, for each architecture,
%   i_lo,<code> and i_hi,<code> (its window), axis_ok,<code>, rot_ok,<code>,
%   ratio_ok,<code> and pass,<code> (0/1), then n_pass, the number that pass. Its one
%   check is n_pass >= 1 in an automatic run and pass,<code> == 1 for the forced
%   architecture (0, and the check fails, when the catalog does not hold it). Its note
%   gives the sources of the rules, the published limits on which they differ and the
%   choice made. Its guide (gbd.trace.guide) reads each architecture's rules with this
%   design's numbers, the count of those that pass and the assumptions of the screening.

axis_layout = char(S.axis_layout);
prop_rotation = char(S.prop_rotation);
architecture = char(S.architecture);
i_target = S.n_out_rpm / S.n_prop_rpm;
auto = strcmp(architecture, 'auto');
defs = gbd.params.definitions();
V = struct('code', {}, 'pass', {}, 'axis_ok', {}, 'rot_ok', {}, 'ratio_ok', {}, ...
    'forced_ok', {}, 'window', {}, 'reason_tr', {}, 'reason_en', {});
for k = 1:numel(C)
    a = C(k);
    axis_ok = strcmp(axis_layout, 'any') || strcmp(a.axis, axis_layout);
    rot_ok = strcmp(prop_rotation, 'any') || strcmp(a.rotation, prop_rotation);
    ratio_ok = a.window(1) <= i_target && i_target <= a.window(2);
    forced_ok = auto || strcmp(a.code, architecture);
    v = struct('code', a.code, 'pass', axis_ok && rot_ok && ratio_ok && forced_ok, ...
        'axis_ok', axis_ok, 'rot_ok', rot_ok, 'ratio_ok', ratio_ok, 'forced_ok', forced_ok, ...
        'window', a.window, 'reason_tr', '', 'reason_en', '');
    [v.reason_tr, v.reason_en] = reasons(v, a, S, i_target, defs);
    V(k) = v;
end
V = reshape(V, 1, []);
e = screenEntry(S, C, V, i_target, auto);
end

% ---------------------------------------------------------------- reasons

function [tr, en] = reasons(v, a, S, i_target, defs)
% Why architecture a (screened as v) does not pass, in Turkish and English; '' when it
% does. S holds the inputs, defs the parameter definitions that name them.
tr = '';
en = '';
if v.pass
    return
elseif ~v.forced_ok
    tr = sprintf('Bu düzen hesaplanmadı, çünkü yalnız seçilen düzen istendi (%s).', ...
        setting(defs, 'architecture', S.architecture, 'tr'));
    en = sprintf('This arrangement was not calculated, because only the chosen one was asked for (%s).', ...
        setting(defs, 'architecture', S.architecture, 'en'));
    return
end
tr = {};
en = {};
if ~v.axis_ok
    t = needs('axis', a.axis);
    tr{end + 1} = sprintf('%s Şu seçim buna uymuyor: %s.', t{1}, setting(defs, 'axis_layout', S.axis_layout, 'tr'));
    en{end + 1} = sprintf('%s This choice does not fit it: %s.', t{2}, setting(defs, 'axis_layout', S.axis_layout, 'en'));
end
if ~v.rot_ok
    t = needs('rotation', a.rotation);
    tr{end + 1} = sprintf('%s Şu seçim buna uymuyor: %s.', t{1}, setting(defs, 'prop_rotation', S.prop_rotation, 'tr'));
    en{end + 1} = sprintf('%s This choice does not fit it: %s.', t{2}, ...
        setting(defs, 'prop_rotation', S.prop_rotation, 'en'));
end
if ~v.ratio_ok
    tr{end + 1} = sprintf('Gereken dişli oranı %s. Bu düzen yalnız %s aralığındaki oranları verebilir.', ...
        gbd.arch.ratioText(i_target, a.window, 'tr'), gbd.arch.windowText(a.window, 'tr'));
    en{end + 1} = sprintf('The gear ratio needed is %s. This arrangement gives only ratios in the range %s.', ...
        gbd.arch.ratioText(i_target, a.window, 'en'), gbd.arch.windowText(a.window, 'en'));
end
tr = strjoin(tr, ' ');
en = strjoin(en, ' ');
end

function s = setting(defs, id, value, lang)
% The input id and its value as the window names them, '<label> = <choice>': its label
% in lang (defs, gbd.params.definitions) and the name of its choice, the dictionary row
% choice_<id>_<value> (an architecture code by gbd.arch.genericName, its code alone
% when it has no short name).
d = defs(strcmp({defs.id}, id));
value = char(value);
T = gbd.ui.str(lang);
if isfield(T, ['choice_' id '_' value])
    name = T.(['choice_' id '_' value]);
else
    [name, short] = gbd.arch.genericName(value, lang);
    if strcmp(short, '—')
        name = value;
    end
end
s = sprintf('%s = %s', d.(['label_' lang]), name);
end

function t = needs(what, value)
% What this axis or rotation of an architecture means, a sentence {Turkish, English}, as
% the parameter model's conflicts say it (gbd.params.definitions).
switch [what ' ' value]
    case 'axis offset'
        t = {'Bu düzende pervane ekseni motor ekseninden kaçıktır.', ...
            'In this arrangement the propeller axis is offset from the engine axis.'};
    case 'axis coaxial'
        t = {'Bu düzende pervane motorla aynı eksendedir.', ...
            'In this arrangement the propeller is on the engine axis.'};
    case 'rotation opposite'
        t = {'Bu düzen pervaneyi motor milinin tersi yönde döndürür.', ...
            'This arrangement turns the propeller opposite to the engine shaft.'};
    case 'rotation same'
        t = {'Bu düzen pervaneyi motor miliyle aynı yönde döndürür.', ...
            'This arrangement turns the propeller in the same direction as the engine shaft.'};
    otherwise
        error('gbd:arch:screen', 'A catalog entry has the %s %s, not one of the catalog''s.', what, value);
end
end

% ---------------------------------------------------------------- trace entry

function e = screenEntry(S, C, V, i_target, auto)
architecture = char(S.architecture);
rows = {
    'i_target',       i_target,              '–',  'iz: derived.ratio'
    'axis_layout',    char(S.axis_layout),   '',   'parametre: axis_layout'
    'prop_rotation',  char(S.prop_rotation), '',   'parametre: prop_rotation'
    'architecture',   architecture,          '',   'parametre: architecture'
    };
planetary = false;
[~, types] = gbd.arch.catalog();
for a = reshape(C, 1, [])
    for stage = reshape(a.stages, 1, [])
        st = asAsked(stage, types, S);      % the stage type the inputs ask for
        name = stageName(st);
        if ~any(strcmp(rows(:, 1), name))
            rows(end + 1, :) = {name, st.published, '–', st.ref_tr}; %#ok<AGROW>
        end
        planetary = planetary || strcmp(st.kind, 'planetary');
    end
end
if planetary
    rows(end + 1, :) = {'planet_counts', S.planet_counts, '–', ...
        ['parametre: planet_counts (' gbd.ui.str('srcnote_30', 'tr') ')']};
end
out = cell(0, 3);
for v = V
    c = v.code;
    out = [out; {    %#ok<AGROW>
        ['i_lo,' c],      v.window(1),         '–'
        ['i_hi,' c],      v.window(2),         '–'
        ['axis_ok,' c],   double(v.axis_ok),   '–'
        ['rot_ok,' c],    double(v.rot_ok),    '–'
        ['ratio_ok,' c],  double(v.ratio_ok),  '–'
        ['pass,' c],      double(v.pass),      '–'
        }];
end
n_pass = nnz([V.pass]);
out(end + 1, :) = {'n_pass', n_pass, '–'};
tex = ['i_{target} = \frac{n_{out}}{n_{prop}},\quad i_{lo,k} = \prod_j \max(i_{s,lo,j},\ i_{p,lo,j}),\quad ' ...
    'i_{hi,k} = \prod_j \min(i_{s,hi,j},\ i_{p,hi,j}),\quad ' ...
    '\mathrm{ratio\_ok}_k = [\,i_{lo,k} \le i_{target} \le i_{hi,k}\,],\quad '];
if auto
    tex = [tex '\mathrm{pass}_k = \mathrm{axis\_ok}_k\,\mathrm{rot\_ok}_k\,\mathrm{ratio\_ok}_k,\quad ' ...
        'n_{pass} = \sum_k \mathrm{pass}_k \ge 1'];
    checks = gbd.trace.check('n_pass', n_pass, '>=', 1);
else
    tex = [tex '\mathrm{pass}_k = \mathrm{axis\_ok}_k\,\mathrm{rot\_ok}_k\,\mathrm{ratio\_ok}_k\,' ...
        '[\,k = \mathrm{' architecture '}\,],\quad n_{pass} = \sum_k \mathrm{pass}_k,\quad ' ...
        '\mathrm{pass}_{\mathrm{' architecture '}} = 1'];
    k = find(strcmp({V.code}, architecture), 1);
    p = 0;
    if ~isempty(k)
        p = double(V(k).pass);
    end
    checks = gbd.trace.check(['pass,' architecture], p, '==', 1);
end
inputs = gbd.trace.inTable(rows);
outputs = gbd.trace.outTable(out);
G = {screenGuide(V, inputs, outputs, checks, auto, 'tr'), screenGuide(V, inputs, outputs, checks, auto, 'en')};
e = gbd.trace.entry('arch.screen', 'Mimari elemesi: pervane ekseni, dönüş yönü ve oran penceresi', ...
    'Architecture screening: propeller axis, direction of rotation and ratio window', tex, ...
    inputs, outputs, ...
    ['gbd.arch.catalog (mimarilerin pervane ekseni, dönüş yönü ve oran penceresi); ' ...
     'NASA RP-1152, Tablo 1, PDF s. 9 (kademe türüne göre anma oran aralığı) ve Tablo 20, ' ...
     'PDF s. 59 (planet kademesinin oran aralığı); Lynwander, Gear Drive Systems, bölüm 9 ' ...
     '(planet dişli dizileri: oran aralığı ve dönüş yönü); Dudley''s Handbook of Practical ' ...
     'Gear Design and Manufacture, 4. baskı, bölüm 9, Şekil 9.33 (planet kademesinin oran ' ...
     'aralığı) ve bölüm 22, denklem 22.4 (komşu planetler arasındaki boşluk); SAE 710433, ' ...
     'Tablo 2, PDF s. 5 (PT6A dişli kutusu, 1971 üretim standardı: ikinci kademe 46/19/84, ' ...
     '1 + 84/46 = 2,83)'], ...
    ['gbd.arch.catalog (propeller axis, direction of rotation and ratio window of the ' ...
     'architectures); NASA RP-1152, Table 1, PDF p. 9 (nominal ratio range by stage type) and ' ...
     'Table 20, PDF p. 59 (ratio range of a planetary stage); Lynwander, Gear Drive Systems, ' ...
     'chapter 9 (planetary gear trains: ratio range and direction of rotation); Dudley''s ' ...
     'Handbook of Practical Gear Design and Manufacture, 4th edition, chapter 9, Figure 9.33 ' ...
     '(ratio range of a planetary stage) and chapter 22, equation 22.4 (clearance between ' ...
     'neighbouring planets); SAE 710433, Table 2, PDF p. 5 (PT6A gearbox, 1971 production ' ...
     'standard: second stage 46/19/84, 1 + 84/46 = 2.83)'], ...
    checks, ...
    ['Her mimari üç kuralla elenir; axis_ok, rot_ok, ratio_ok ve pass 1 (sağlanıyor) ya da ' ...
     '0''dır (köşeli parantez, içindeki önerme doğruysa 1, değilse 0). axis_ok: pervane ekseni ' ...
     'yerleşimi “Fark etmez” ya da mimarinin pervane ekseni (gbd.arch.catalog). rot_ok: pervane ' ...
     'dönüş yönü “Fark etmez” ya da ' ...
     'mimarinin dönüş yönü; yön motor çıkış miline göredir: dış temas dönüşü ters çevirir, ' ...
     'çemberi sabit planet kademesi çevirmez (Lynwander, bölüm 9), bu yüzden M0 ve M1 ' ...
     'pervaneyi ters, M2, M3 (iki dış temas) ve M4 aynı yönde döndürür. Yıldız (taşıyıcısı ' ...
     'sabit) kademesi olan mimari yoktur, onun kuralı yazılmaz. ratio_ok: hedef oran ' ...
     'mimarinin oran penceresinde kalır; j kademesinin oranı arama aralıklarının verdiği ' ...
     'aralıkta (i_s) ve yayımlanmış sınırında (i_p, girdi tablosu) kalır, pencere bunların ' ...
     'uçlarının çarpımıdır ve 0,001''e dışa yuvarlanır (gbd.arch.catalog). Planet ' ...
     'kademesinde kaynaklar ayrışır: Lynwander 2–10, Dudley (bölüm 9, Şekil 9.33) 3–9, ' ...
     'RP-1152 (Tablo 20, PDF s. 59) 4–10 verir; geniş aralık kullanılır, çünkü PT6A''nın ' ...
     'gerçek ikinci kademesi 2,83''tür (SAE 710433, Tablo 2, PDF s. 5: güneş/planet/çember ' ...
     '46/19/84, 1 + 84/46 = 2,83). Planet sayısının sınırı girdi ' ...
     'tablosundaki aranacak planet sayılarıdır (3–5, K_γ tablosunun aralığı: rgb_inputs.Kgam, ' ...
     'AGMA 6123-C16 Tablo 7); asıl sınır aramadaki komşu planet boşluğu kuralıdır (Dudley, ' ...
     'bölüm 22, denklem 22.4). Parametre modeli pervane devrini seçilebilir mimarilerin ' ...
     'pencerelerinin zarfıyla sınırlar (gbd.arch.hull); iki pencerenin arasındaki bir oranı ' ...
     'bu eleme söyler. Otomatik koşuda (mimari: otomatik) elemeden geçen her mimari ' ...
     'aranır ve en az biri geçmelidir; zorlanmış koşuda yalnız seçilen mimari aday olur ' ...
     '(öbürlerinin pass değeri 0) ve o geçmelidir.'], ...
    ['Each architecture is screened by three rules; axis_ok, rot_ok, ratio_ok and pass are 1 ' ...
     '(met) or 0 (a square bracket is 1 when the statement in it holds, 0 otherwise). ' ...
     'axis_ok: the propeller axis layout “Either” or the propeller axis of the architecture ' ...
     '(gbd.arch.catalog). rot_ok: the propeller direction of rotation “Either” or the direction of rotation of the architecture, relative ' ...
     'to the engine output shaft: an external mesh reverses the rotation, a planetary stage ' ...
     'with a fixed ring does not (Lynwander, chapter 9), so M0 and M1 turn the propeller the ' ...
     'opposite way, M2, M3 (two external meshes) and M4 the same way. No architecture has a ' ...
     'star stage (fixed carrier), so its rule is not written. ratio_ok: the target ratio ' ...
     'lies in the ratio window of the architecture; the ratio of stage j stays in the range ' ...
     'its search ranges give (i_s) and within its published limit (i_p, inputs table), the ' ...
     'window is the product of their ends, rounded outward to 0.001 (gbd.arch.catalog). For ' ...
     'a planetary stage the sources differ: Lynwander gives 2–10, Dudley (chapter 9, Figure ' ...
     '9.33) 3–9, RP-1152 (Table 20, PDF p. 59) 4–10; the wide range is used, as the real ' ...
     'second stage of the PT6A is 2.83 (SAE 710433, Table 2, PDF p. 5: sun/planet/ring ' ...
     '46/19/84, 1 + 84/46 = 2.83). The planet count is limited by the ' ...
     'planet counts to search of the inputs table (3–5, the range of the K_γ table: ' ...
     'rgb_inputs.Kgam, AGMA 6123-C16 Table 7); the actual limit is the neighbouring planet ' ...
     'clearance rule of the search (Dudley, chapter 22, equation 22.4). The parameter model ' ...
     'bounds the propeller speed by the hull of the windows of the selectable architectures ' ...
     '(gbd.arch.hull); a ratio between two windows is reported by this screening. In an ' ...
     'automatic run (architecture: automatic) every architecture that passes is searched and at ' ...
     'least one must pass; in a forced run only the chosen architecture is a candidate (pass ' ...
     'is 0 for the others) and it must pass.'], G{:});
end

function g = screenGuide(S, inputs, outputs, checks, auto, lang)
% The guide of arch.screen in lang: S is the screening of each architecture (V of
% gbd.arch.screen).
tr = strcmp(lang, 'tr');
V = gbd.trace.guideValues(inputs, outputs);
n = @(x) gbd.ui.fmt(x, lang);
design = cell(1, 0);
terms = cell(1, 0);
for v = reshape(S, 1, [])
    c = v.code;
    V(['p_' c]) = struct('x', double(v.pass), 'u', '–');
    terms{end + 1} = ['p_' c]; %#ok<AGROW>
    window = gbd.arch.windowText(v.window, lang);                     % rounded inward
    if v.ratio_ok
        ratio = gbd.ui.byLang(lang, 'içinde', 'inside it');
    else
        ratio = gbd.ui.byLang(lang, 'dışında', 'outside it');
    end
    fits = {gbd.ui.byLang(lang, 'uygun değil', 'does not fit'), gbd.ui.byLang(lang, 'uygun', 'fits')};
    why = cell(1, 0);
    if ~v.forced_ok
        why{end + 1} = gbd.ui.byLang(lang, 'zorlanmış koşuda istenmedi', 'not requested in a forced run'); %#ok<AGROW>
    end
    if ~v.axis_ok
        why{end + 1} = gbd.ui.byLang(lang, 'pervane ekseni girdiyle uyuşmuyor', 'its propeller axis conflicts with the input'); %#ok<AGROW>
    end
    if ~v.rot_ok
        why{end + 1} = gbd.ui.byLang(lang, 'dönüş yönü girdiyle uyuşmuyor', 'its direction of rotation conflicts with the input'); %#ok<AGROW>
    end
    if ~v.ratio_ok
        why{end + 1} = gbd.ui.byLang(lang, 'hedef oran penceresinin dışında', 'the target ratio lies outside its window'); %#ok<AGROW>
    end
    if v.pass
        verdict = gbd.ui.byLang(lang, 'geçer, aday olur (p = 1)', 'passes and is a candidate (p = 1)');
    else
        verdict = [gbd.ui.byLang(lang, 'geçmez (p = 0): ', 'does not pass (p = 0): ') strjoin(why, '; ')];
    end
    design{end + 1} = sprintf(gbd.ui.byLang(lang, '%s: oran penceresi %s; i_target = %s %s; eksen %s; dönüş yönü %s; %s.', ...
        '%s: ratio window %s, i_target = %s %s; the axis %s, the direction of rotation %s; %s.'), c, window, ...
        n(V('i_target').x), ratio, fits{1 + v.axis_ok}, fits{1 + v.rot_ok}, verdict); %#ok<AGROW>
end
items = {{'Elemeden geçen mimari sayısı (p_k, mimari k''nin pass,k satırı).', ...
    'The number of architectures that pass (p_k, the row pass,k of architecture k).', ...
    {'n_pass', strjoin(terms, ' + '), @(x) sumOf(x, terms)}}};
design = [design, gbd.trace.guideCalc(V, items, lang)];
meaning = gbd.trace.guideChecks(checks, lang, {'n_pass'}, 'Units', V);
passed = {S([S.pass]).code};
if isempty(passed)
    meaning{end + 1} = gbd.ui.byLang(lang, 'Hiçbir mimari geçmedi: hesap burada durur.', ...
        'No architecture passed: the run stops here.');
else
    meaning{end + 1} = sprintf(gbd.ui.byLang(lang, 'Aday mimariler: %s. Her biri kendi diş sayısı aramasını yapar.', ...
        'Candidate architectures: %s. Each runs its own tooth-count search.'), strjoin(passed, ', '));
end
if ~auto
    meaning{end + 1} = gbd.ui.byLang(lang, ['Zorlanmış koşuda yalnız istenen mimari aranır; öbür mimarilerin ' ...
        'kuralları bilgi içindir.'], ['In a forced run only the chosen architecture is searched; the ' ...
        'rules of the others are for information.']);
end
if tr
    purpose = ['Bu adım katalogdaki mimarilerden hangilerinin bu tasarıma uygun olduğunu bulur: pervane ' ...
        'ekseni (motor eksenine kaçık ya da eş eksenli), pervanenin motor çıkış miline göre dönüş yönü ' ...
        've hedef oranın mimarinin oran penceresinde olup olmadığı. Geçen mimariler aday olur ve ' ...
        'sonraki adımlarda kendi diş takımlarıyla aranır.'];
    method = {
        ['Oran penceresi: her kademenin oranı, arama aralıklarının verdiği aralıkta (i_s) ve kademe ' ...
         'türünün yayımlanmış sınırında (i_p) kalır; mimarinin penceresi bu uçların çarpımıdır (NASA ' ...
         'RP-1152, Tablo 1 ve Tablo 20; Lynwander, Gear Drive Systems, bölüm 9):' newline ...
         'i_lo,k = Π max(i_s,lo,j; i_p,lo,j),  i_hi,k = Π min(i_s,hi,j; i_p,hi,j)']
        ['Eksen ve dönüş yönü: girdinin istediği eksen ve yön mimarininkiyle aynı ya da serbest olmalıdır; ' ...
         'bir dış kavrama dönüşü ters çevirir, çemberi sabit bir planet kademesi çevirmez (Lynwander, ' ...
         'bölüm 9). Köşeli parantez, içindeki önerme doğruysa 1, değilse 0''dır:' newline ...
         'p_k = [i_lo,k ≤ i_target ≤ i_hi,k]·[eksen uygun]·[dönüş yönü uygun]  (tabloda pass,k)']};
    next = {'teeth.rules (Diş sayısı kuralları): elemeden geçen her mimari kendi diş takımlarını arar.'};
    if auto
        next{end + 1} = ['arch.select (Mimari seçimi): n_pass, sıralamaya girebilecek aday sayısıdır; ' ...
            'tasarım veren adaylar sıralanır.'];
    end
    assumptions = {
        ['Planet kademesinin yayımlanmış oran aralığı kaynaklara göre değişir (2–10, 3–9, 4–10); geniş ' ...
         'aralık kullanılır, çünkü gerçek bir uçak dişli kutusunda 2,83''lük bir planet kademesi vardır.']
        'Taşıyıcısı sabit (yıldız) bir kademe katalogda yoktur.'
        ['Planet sayısı 3–5 ile sınırlıdır: yük paylaşım katsayısının tablosu bu aralığı kapsar; asıl ' ...
         'sınır aramadaki planet boşluğu kuralıdır.']};
else
    purpose = ['This step finds which architectures of the catalog suit this design: the propeller axis ' ...
        '(offset from or coaxial with the engine axis), the direction of rotation of the propeller ' ...
        'relative to the engine output shaft, and whether the target ratio lies in the ratio window of ' ...
        'the architecture. Those that pass become candidates and are searched with their own tooth sets ' ...
        'in the steps after it.'];
    method = {
        ['Ratio window: the ratio of each stage stays within the range its search ranges give (i_s) and ' ...
         'within the published limit of its stage type (i_p); the window of the architecture is the ' ...
         'product of these ends (NASA RP-1152, Table 1 and Table 20; Lynwander, Gear Drive Systems, ' ...
         'chapter 9):' newline ...
         'i_lo,k = Π max(i_s,lo,j, i_p,lo,j),  i_hi,k = Π min(i_s,hi,j, i_p,hi,j)']
        ['Axis and direction of rotation: the axis and direction the input asks for must be those of the ' ...
         'architecture, or left free; an external mesh reverses the rotation, a planetary stage with a ' ...
         'fixed ring does not (Lynwander, chapter 9). A square bracket is 1 when the statement in it ' ...
         'holds, 0 otherwise:' newline ...
         'p_k = [i_lo,k ≤ i_target ≤ i_hi,k]·[the axis fits]·[the direction of rotation fits]  (the row pass,k)']};
    next = {'teeth.rules (Tooth-count rules): each architecture that passes searches its own tooth sets.'};
    if auto
        next{end + 1} = ['arch.select (Architecture selection): n_pass is the number of candidates that can ' ...
            'enter the ranking; those that give a design are ranked.'];
    end
    assumptions = {
        ['The published ratio range of a planetary stage differs between sources (2–10, 3–9, 4–10); the ' ...
         'wide range is used, as a real aircraft gearbox has a planetary stage of 2.83.']
        'A stage with a fixed carrier (a star stage) is not in the catalog.'
        ['The planet count is limited to 3–5: the table of the load sharing factor covers this range; the ' ...
         'actual limit is the planet gap rule of the search.']};
end
g = gbd.trace.guide(purpose, method, design, meaning, next, assumptions);
end

function x = sumOf(v, names)
% The sum of the values of names.
x = 0;
for k = 1:numel(names)
    x = x + v(names{k});
end
end


function name = stageName(st)
% The input row of a stage type: the ratio of a parallel stage by its teeth, of a
% planetary stage (fixed ring, carrier output) by its kind.
if strcmp(st.kind, 'planetary')
    name = 'i_planetary';
else
    name = ['i_' st.kind ',' st.tooth];
end
end

function st = asAsked(st, types, S)
% Stage st of a catalog entry as the inputs S ask for it: a stage whose tooth an input
% chooses (tooth 'input': the first stage of M1) takes the tooth stage1_tooth asks for,
% with the published limits and source of that stage type (types of gbd.arch.catalog);
% any other stage stays as it is.
if ~strcmp(st.tooth, 'input')
    return
end
tooth = char(S.stage1_tooth);
t = types(strcmp({types.kind}, st.kind) & strcmp({types.tooth}, tooth));
if ~isscalar(t)
    error('gbd:arch:tooth', 'No %s stage with the tooth stage1_tooth = %s.', st.kind, tooth);
end
[st.tooth, st.published, st.ref_tr, st.ref_en] = deal(t.tooth, t.published, t.ref_tr, t.ref_en);
end
