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
tex = ['i_{target} = \frac{n_{out}}{n_{prop}},\quad i_{lo,k} = \prod_j \max(i_{s,lo,j},\ i_{p,lo,j}),\quad i_{hi,k} ' ...
    '= \prod_j \min(i_{s,hi,j},\ i_{p,hi,j}),\quad \mathrm{ratio\_ok}_k = [\,i_{lo,k} \le i_{target} \le ' ...
    'i_{hi,k}\,],\quad '];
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
e = gbd.trace.entry('arch.screen', 'Uygun düzenler: pervane ekseni, dönüş yönü ve dişli oranı', ...
    'Suitable arrangements: propeller axis, direction of rotation and gear ratio', tex, ...
    inputs, outputs, ...
    ['Bu uygulamanın düzen listesi (her düzenin pervane ekseni, dönüş yönü ve oran aralığı); ' ...
     'NASA RP-1152, Tablo 1, PDF s. 9 (kademe türüne göre anma oran aralığı) ve Tablo 20, ' ...
     'PDF s. 59 (planet kademesinin oran aralığı); Lynwander, Gear Drive Systems, bölüm 9 ' ...
     '(planet dişli dizileri: oran aralığı ve dönüş yönü); Dudley''s Handbook of Practical ' ...
     'Gear Design and Manufacture, 4. baskı, bölüm 9, Şekil 9.33 (planet kademesinin oran ' ...
     'aralığı) ve bölüm 22, denklem 22.4 (komşu planetler arasındaki boşluk); SAE 710433, ' ...
     'Tablo 2, PDF s. 5 (PT6A dişli kutusu, 1971 üretim standardı: ikinci kademe 46/19/84, ' ...
     '1 + 84/46 = 2,83)'], ...
    ['List of arrangements of this app (propeller axis, direction of rotation and range of ratios of ' ...
     'each arrangement); NASA RP-1152, Table 1, PDF p. 9 (nominal ratio range by stage type) and ' ...
     'Table 20, PDF p. 59 (ratio range of a planetary stage); Lynwander, Gear Drive Systems, ' ...
     'chapter 9 (planetary gear trains: ratio range and direction of rotation); Dudley''s ' ...
     'Handbook of Practical Gear Design and Manufacture, 4th edition, chapter 9, Figure 9.33 ' ...
     '(ratio range of a planetary stage) and chapter 22, equation 22.4 (clearance between ' ...
     'neighbouring planets); SAE 710433, Table 2, PDF p. 5 (PT6A gearbox, 1971 production ' ...
     'standard: second stage 46/19/84, 1 + 84/46 = 2.83)'], ...
    checks, ...
    ['Çıktı tablosunda 1, koşulun sağlandığını, 0 sağlanmadığını gösterir. axis_ok satırı pervane ekseninin, rot_ok ' ...
     'satırı dönüş yönünün, ratio_ok satırı oranın sonucudur. Hepsi sağlanırsa pass satırı 1 olur. Aralıkların ' ...
     'uçları 0,001 basamağında dışa doğru yuvarlanır. Motor ve görev sayfası pervane devri için bütün düzenleri ' ...
     'kapsayan bir sınır gösterir. Hiçbir düzenin aralığına girmeyen bir ara değeri ancak bu adım yakalar.'], ...
    ['In the table of outputs 1 shows that a condition is met, 0 that it is not. The rows axis_ok, rot_ok and ' ...
     'ratio_ok stand for the propeller axis, the direction of rotation and the ratio. The row pass is 1 when all ' ...
     'are met. The ends of the ranges are rounded outward to 0.001. The page Engine and mission shows a limit for ' ...
     'the propeller speed that covers all arrangements. Only this step catches a ratio that lies between the ranges ' ...
     'of two arrangements.'], G{:});
end

function g = screenGuide(S, inputs, outputs, checks, auto, lang)
% The guide of arch.screen in lang: S is the screening of each architecture (V of
% gbd.arch.screen). The part 'design' reads each architecture in the words of its reason.
item = @gbd.trace.guideItem;
V = gbd.trace.guideValues(inputs, outputs);
design = cell(1, 0);
terms = cell(1, 0);
for v = reshape(S, 1, [])
    V(['p_' v.code]) = struct('x', double(v.pass), 'u', '–');
    terms{end + 1} = ['p_' v.code]; %#ok<AGROW>
    window = gbd.arch.windowText(v.window, lang);                     % rounded inward
    name = v.code;                          % with its short name, where the arrangement has one
    [~, short] = gbd.arch.genericName(v.code, lang);
    if ~strcmp(short, '—')
        name = sprintf('%s (%s)', v.code, short);
    end
    if v.pass
        design{end + 1} = sprintf(gbd.ui.byLang(lang, ['%s bu motora uyuyor. Oranı %s aralığında olabilir ve ' ...
            'gereken oran (%s) bu aralıktadır. Pervane ekseni ve dönüş yönü de istenene uyar.'], ...
            ['%s suits this engine. Its ratio can lie in the range %s, and the ratio needed (%s) is in it. The ' ...
            'propeller axis and the direction of rotation also match what was asked for.']), name, window, ...
            gbd.ui.fmt(V('i_target').x, lang)); %#ok<AGROW>
    elseif ~v.forced_ok
        design{end + 1} = sprintf(gbd.ui.byLang(lang, ['%s hesaplanmadı, çünkü girdide başka bir düzen seçildi. ' ...
            'Verebildiği oran aralığı %s.'], ['%s was not calculated, because another arrangement was chosen in the ' ...
            'inputs. Its range of ratios is %s.']), name, window); %#ok<AGROW>
    else                                    % the reason, as the comparison of the arrangements gives it
        design{end + 1} = [sprintf(gbd.ui.byLang(lang, '%s bu motora uymuyor. ', '%s does not suit this engine. '), ...
            name) v.(['reason_' lang])]; %#ok<AGROW>
    end
end
items = {{'Uygun düzenlerin sayısı (uygunsa p = 1).', 'The number of suitable arrangements (p = 1 for a suitable one).', ...
    {'n_pass', strjoin(terms, ' + '), @(x) sumOf(x, terms)}}};
design = [design, gbd.trace.guideCalc(V, items, lang)];
meaning = gbd.trace.guideChecks(checks, lang, {'n_pass'}, 'Units', V);
passed = {S([S.pass]).code};
if isempty(passed)
    meaning{end + 1} = gbd.ui.byLang(lang, ['Bu motora uyan düzen yok, hesap burada durur. Her düzenin nedeni “Bu ' ...
        'tasarımda” bölümünde yazar. Pervane ekseni, dönüş yönü ya da pervane devri değişirse uygun bir düzen ' ...
        'çıkabilir.'], ['No arrangement suits this engine, so the calculation stops here. The reason for each one ' ...
        'stands under “For this design”. Another propeller axis, direction of rotation or propeller speed may make ' ...
        'one suitable.']);
else
    meaning{end + 1} = sprintf(gbd.ui.byLang(lang, 'Hesaplanan düzenler: %s. Her birinin diş sayıları ayrı ayrı aranır.', ...
        'Arrangements calculated: %s. The tooth counts of each are searched separately.'), strjoin(passed, ', '));
end
if ~auto
    meaning{end + 1} = gbd.ui.byLang(lang, ['Düzen girdide seçildi. Bu yüzden yalnız o düzen hesaplanır. Diğer ' ...
        'düzenlerin aralıkları bilgi içindir.'], ['The arrangement was chosen in the inputs, so only this one is ' ...
        'calculated. The ranges of the others are for information.']);
end
if strcmp(lang, 'tr')
    purpose = ['Düzen, dişlilerin ve millerin kutu içindeki yerleşimidir. Bu adım, uygulamanın bildiği düzenlerden ' ...
        'hangilerinin bu motora uyduğunu bulur. Üç şeye bakılır: pervane ekseninin yeri, pervanenin dönüş yönü ve ' ...
        'dişli oranı. Yalnız uyan düzenler hesaplanır.'];
    method = {
        item(['Bir düzen yalnız belli bir aralıkta oran verebilir. Her kademenin oranı iki koşulu sağlamalıdır. ' ...
            'Aranan diş sayılarıyla elde edilebilmeli (i_s) ve kademe türü için yayımlanmış sınırların içinde ' ...
            'kalmalıdır (i_p). Kademelerin alt sınırları çarpılınca düzenin alt sınırı, üst sınırları çarpılınca ' ...
            'üst sınırı bulunur (NASA RP-1152, Tablo 1 ve Tablo 20; Lynwander, Gear Drive Systems, bölüm 9).'], ...
            'i_lo,k = Π max(i_s,lo,j; i_p,lo,j),  i_hi,k = Π min(i_s,hi,j; i_p,hi,j)')
        item(['Düzenin pervane ekseni ve dönüş yönü istenenle aynı olmalıdır. Girdi “Fark etmez” ise her düzen ' ...
            'uyar. Dıştan kavrayan iki dişli dönüş yönünü ters çevirir. Halkası sabit bir planet kademesi dönüş ' ...
            'yönünü değiştirmez (Lynwander, bölüm 9). Bu yüzden M0 ve M1 pervaneyi motorun tersi yönde döndürür. ' ...
            'M2, M3 ve M4 aynı yönde döndürür. Köşeli parantez, içindeki koşul sağlanırsa 1, sağlanmazsa 0 değerini ' ...
            'alır.'], ...
            'p_k = [i_lo,k ≤ i_target ≤ i_hi,k]·[eksen uygun]·[dönüş yönü uygun]')};
    next = {'teeth.rules (Diş sayısı kuralları): uyan her düzenin diş sayıları aranır.'};
    if auto
        next{end + 1} = ['arch.select (Düzen seçimi): tasarım bulunan düzenler hafiften ağıra sıralanır. En çok ' ...
            'n_pass düzen sıralanabilir.'];
    end
    assumptions = {
        ['Kaynaklar bir planet kademesinin oranı için farklı aralıklar verir: 2–10 (Lynwander, bölüm 9), 3–9 ' ...
         '(Dudley, bölüm 9, Şekil 9.33) ve 4–10 (NASA RP-1152, Tablo 20, PDF s. 59). Uygulama en geniş aralığı ' ...
         'kullanır. Örneğin PT6A motorunun dişli kutusunda, oranı 2,83 olan bir planet kademesi vardır (SAE 710433, ' ...
         'Tablo 2, PDF s. 5: güneş/planet/halka 46/19/84, 1 + 84/46 = 2,83).']
        'Taşıyıcısı sabit duran bir kademe (yıldız kademesi) uygulamanın düzenlerinde yoktur.'
        ['Planet sayısı 3 ile 5 arasındadır. Yük paylaşımı katsayısının tablosu yalnız bu sayıları kapsar (AGMA ' ...
         '6123-C16, Tablo 7). Planetlerin arasında yeterli boşluk kalması, diş sayıları aranırken kontrol edilir ' ...
         '(Dudley, bölüm 22, denklem 22.4).']};
else
    purpose = ['An arrangement is how the gears and shafts are placed in the gearbox. This step finds which of the ' ...
        'arrangements the app knows suit this engine. It looks at three things: where the propeller axis lies, ' ...
        'which way the propeller turns and the gear ratio. Only those that suit are calculated.'];
    method = {
        item(['An arrangement gives only ratios within a certain range. The ratio of each stage must meet two ' ...
            'conditions. The tooth counts searched must be able to give it (i_s), and it must lie within the limits ' ...
            'published for the type of stage (i_p). Multiplying the lower ends of the stages, and then the upper ' ...
            'ends, gives the range of the arrangement (NASA RP-1152, Table 1 and Table 20; Lynwander, Gear Drive ' ...
            'Systems, chapter 9).'], ...
            'i_lo,k = Π max(i_s,lo,j, i_p,lo,j),  i_hi,k = Π min(i_s,hi,j, i_p,hi,j)')
        item(['The propeller axis and the direction of rotation must be those asked for. If the input is “Either”, ' ...
            'every arrangement fits. Two external gears in mesh reverse the direction of rotation. A planetary ' ...
            'stage with a fixed ring does not (Lynwander, chapter 9). M0 and M1 therefore turn the propeller ' ...
            'opposite to the engine. M2, M3 and M4 turn it the same way. A square bracket is 1 if the condition in ' ...
            'it is met, 0 if not.'], 'p_k = [i_lo,k ≤ i_target ≤ i_hi,k]·[axis fits]·[direction fits]')};
    next = {'teeth.rules (Tooth-count rules): the tooth counts of each suitable arrangement are searched.'};
    if auto
        next{end + 1} = ['arch.select (Choice of the arrangement): the arrangements for which a design is found are ' ...
            'listed from light to heavy. At most n_pass arrangements can be selected from.'];
    end
    assumptions = {
        ['The sources give different ranges for the ratio of a planetary stage: 2–10 (Lynwander, chapter 9), 3–9 ' ...
         '(Dudley, chapter 9, Figure 9.33) and 4–10 (NASA RP-1152, Table 20, PDF p. 59). The app uses the widest ' ...
         'range. A real aircraft gearbox, that of the PT6A engine, has a planetary stage with a ratio of 2.83 (SAE ' ...
         '710433, Table 2, PDF p. 5: sun/planet/ring 46/19/84, 1 + 84/46 = 2.83).']
        'The arrangements of the app have no stage with a fixed carrier (a star stage).'
        ['The number of planets is between 3 and 5. The table of the load sharing factor covers only these numbers ' ...
         '(AGMA 6123-C16, Table 7). That enough gap remains between the planets is checked while the tooth counts ' ...
         'are searched (Dudley, chapter 22, equation 22.4).']};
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
