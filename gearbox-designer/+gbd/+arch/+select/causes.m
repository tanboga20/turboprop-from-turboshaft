function [tr, en] = causes(code, c, win, noun)
%CAUSES Why the tooth sets of an architecture give no valid design: each cause with its count.
%   [tr, en] = gbd.arch.select.causes(code, c, win)
%   [tr, en] = gbd.arch.select.causes(code, c, win, noun)
%
%   The message of an architecture run whose tooth sets all fail in the sizing. code is
%   the architecture code ('M1'), win = [lo hi] its ratio window and c the count of the
%   causes (gbd.arch.select.countCause): one field per cause, each with n, the number of
%   tooth sets that cause stopped (each set counted once, at the first step it fails),
%   and best, the reading (gbd.arch.select.reading) of the set that came nearest to
%   passing it. The causes this function words:
%     <stage>_gears  the stage passes with no module: its gear safety factors (S_H and
%                    S_F, at the rated torque and in the static check)
%     <stage>_gap    the planetary stage passes with no module: none leaves the smallest
%                    post gap between neighbouring planets (g_post)
%     <stage>_L10    ... a life of its planet bearing (L_10,mis of ISO 281 or L_nm of ISO 16281)
%     <stage>_s0     ... the static safety of its planet bearing (s_0)
%     <stage>_film, <stage>_pressure, <stage>_temperature   ... the oil film, the mean
%                    pressure or the oil outlet temperature of its plain planet bearing
%                    (gbd.arch.stage.plainPlanetarySize)
%     shaft          a shaft finds no diameter up to the largest one (shaft_d_max)
%     DN             a main bearing exceeds the DN limit
%     critical       a shaft misses the critical speed margin
%     fit            a gear's root circle lies inside its shaft, so that the gear can
%                    be neither fitted on it nor cut on it (gbd.arch.layout.gearFit:
%                    d_f >= d_o)
%     layout         no axis offset meets the clearance, angle and phasing rules of
%                    the layout (gbd.arch.m3.offset), a cause without a reading
%     offset         an axis offset meets these rules, but none at or above the input
%                    offset_min_mm; its reading is the largest offset that meets them
%                    (value) against offset_min_mm (limit) [mm]
%     tip            a tip comes nearer than c_min modules to a shaft or bearing that
%                    it passes (gbd.arch.m3.run: an idler's gear or pinion, the output
%                    gear against the input shaft's front bearing)
%   with <stage> stage1 or stage2 (the first or the second stage) or stage (the stage of
%   a one-stage architecture). tr (Turkish) and en (English) are whole sentences: the number
%   of sets tried, the most frequent cause with its count, the other causes that stopped at
%   least one set with theirs (the most frequent first, equal counts in the order of the
%   fields), then the reading of the set the most frequent cause stopped that came nearest
%   to passing: the shaft in words when the reading has
%   one, the check with its value and its limit, each rounded away from the other (the
%   value down and the limit up below a lower limit, the other way round above an upper
%   one), so that the value never reads as meeting the limit. It is no 'best value': the
%   film, the pressure and the
%   temperature of a plain bearing trade against each other over its diameters, and another
%   bearing can have, say, a lower pressure but fail on its film. When the count has the field only
%   (gbd.arch.select.countOnly), it says instead which limit really stands in the way: for
%   each of the three, the number of sets that pass every other check and fail on it
%   alone, with their best value, and the input that moves it (the dictionary rows
%   cause_only*); that lifting the limit of the most frequent cause alone is not enough,
%   when no set fails on it alone; or that no single limit is enough. Last the ratios the
%   architecture can give, as the screening writes them (gbd.arch.windowText). The same numbers in the number format of
%   each language (gbd.ui.fmt).
%   After the most frequent cause and its reading stands what to change against it (the
%   dictionary rows cause_next_*), unless the message says it already; the other causes follow.
%   A count of the cause offset adds, whichever cause is the most frequent, what to do
%   about the input, as the conflict messages of the inputs say it: the input by its
%   label (gbd.params.definitions) with its value, once (never by
%   its id, as no message of the app shows a parameter id), the direction and the
%   bound, at most the largest axis offset that meets the rules of the layout (the
%   dictionary row cause_offset of data/strings; the value and the offset with two
%   decimals, the offset rounded down, so that a value entered as shown is reached, the
%   value rounded up). Its best value is that sentence, not the reading.
%   noun (optional) names what the counts count when they are not the tooth counts of the
%   whole architecture: a struct with tr (Turkish) and en and en_one (English, plural and
%   singular), gbd.arch.select.pairNoun; gbd.arch.m2.run and gbd.arch.m3.run
%   count pairs of the sets of their two stages. A cause of one stage (<stage>_*) whose
%   count has the field
%   sets, the distinct sets of that stage it stopped, adds them after its count
%   ('49,172 combinations, 1,896 different ones in the first stage'), so that the message
%   meets the counts of the trace. A total of one is counted in the singular (en_one).
%   Error gbd:arch:cause for a field that is none of these causes.

if nargin < 4 || isempty(noun)
    noun = struct('tr', 'diş sayısı bileşimi', 'en', 'combinations of tooth counts', ...
        'en_one', 'combination of tooth counts');
end
ids = reshape(fieldnames(c), 1, []);
words = cellfun(@causeWords, ids, 'UniformOutput', false);
n = cellfun(@(id) c.(id).n, ids);
[~, k] = sort(n, 'descend');                % stable: equal counts keep the field order
k = k(n(k) > 0);
best = {'', ''};
if ~isempty(k) && ~isempty(c.(ids{k(1)}).best) && ~strcmp(ids{k(1)}, 'offset')
    r = c.(ids{k(1)}).best;
    best = {sprintf(' Bu nedenle elenenlerden sınıra en yakın olanında %s.', readingText(r, 'tr')), ...
        sprintf(' Of those this cause rules out, the one nearest to the limit has %s.', readingText(r, 'en'))};
end
first = {'', ''};                           % the limit that really stands in the way, said first
if ~isempty(k) && isfield(c.(ids{k(1)}), 'only')
    [first, best] = cellfun(@(lang) onlyText(c, ids{k(1)}, lang), {'tr', 'en'}, 'UniformOutput', false);
end
if isfield(c, 'offset') && c.offset.n > 0
    best = cellfun(@(s, lang) [s ' ' offsetAdvice(c.offset.best, lang)], best, {'tr', 'en'}, ...
        'UniformOutput', false);
end
part = @(j, lang) sprintf('%s (%s%s)', words{j}{1 + strcmp(lang, 'en')}, countOf(n(j), lang), ...
    setsOf(ids{j}, c.(ids{j}), lang));
list = @(lang) arrayfun(@(j) part(j, lang), k, 'UniformOutput', false);
next = {'', ''};                            % what to do about the most frequent cause
if ~isempty(k)
    next = cellfun(@(lang) nextStep(ids{k(1)}, c.(ids{k(1)}), lang), {'tr', 'en'}, 'UniformOutput', false);
end
tr = sprintf(['%s: %s %s denendi, hiçbiri geçerli bir tasarım vermedi.%s%s Bu düzen yalnız %s ' ...
    'aralığındaki oranları verebilir.'], code, gbd.ui.fmt(sum(n), 'tr'), noun.tr, first{1}, ...
    causeList(list('tr'), 'En sık neden: ', [best{1} next{1}], 'Diğer nedenler: '), gbd.arch.windowText(win, 'tr'));
counted = noun.en;
if sum(n) == 1
    counted = noun.en_one;
end
en = sprintf('%s: %s %s tried, but none gives a valid design.%s%s This arrangement gives only ratios in the range %s.', ...
    code, gbd.ui.fmt(sum(n), 'en'), counted, first{2}, ...
    causeList(list('en'), 'Most frequent cause: ', [best{2} next{2}], 'Other causes: '), gbd.arch.windowText(win, 'en'));
end

function s = nextStep(id, x, lang)
% What to change against the cause id with its count x: one or two sentences after a space,
% with the inputs by their labels (the dictionary rows cause_next_*); '' for a cause whose
% reading says it already (the axis offset, a limit of the plain bearing with the field only).
s = '';
if strcmp(id, 'offset') || isfield(x, 'only')
    return
end
shaft = '';                                 % the shaft of the reading nearest to passing
if ~isempty(x.best) && isfield(x.best, 'shaft')
    shaft = x.best.shaft;
end
prop = strcmp(shaft, 'prop');
switch regexprep(id, '^stage\d?_', '')
    case 'gears'
        [key, inputs] = deal('gears', {'gear_steel'});
    case 'gap'
        [key, inputs] = deal('gap', {'planet_counts'});
    case 'L10'
        [key, inputs] = deal('L10', {'planet_steel', 'planet_bearing', 'L10_req_h'});
    case 's0'
        [key, inputs] = deal('s0', {'planet_bearing'});
    case {'film', 'pressure', 'temperature'}
        [key, inputs] = deal('plain', {'planet_bearing'});
    case 'shaft'
        keys = {'shaft', 'shaft_prop'};
        [key, inputs] = deal(keys{1 + prop}, {});
    case 'DN'
        speeds = {'n_out_rpm', 'n_prop_rpm'};
        [key, inputs] = deal('DN', speeds(1 + prop));
    case 'critical'
        keys = {'critical', 'critical_prop'};
        speeds = {'n_out_rpm', 'overhang_mm'};
        [key, inputs] = deal(keys{1 + prop}, speeds(1 + prop));
    otherwise                               % fit, layout, tip: other tooth counts
        [key, inputs] = deal('ratio', {'n_prop_rpm'});
end
names = cellfun(@(in) inputName(in, lang), inputs, 'UniformOutput', false);
s = [' ' sprintf(gbd.ui.str(['cause_next_' key], lang), names{:})];
end

function s = causeList(parts, first, reading, others)
% The causes in the order given, each part after a space: the first after the words first,
% then the reading of the first with its advice, then the others after the words others.
s = '';
if ~isempty(parts)
    s = [' ' first parts{1} '.' reading];
end
if numel(parts) > 1
    s = [s ' ' others strjoin(parts(2:end), ', ') '.'];
end
end

function s = countOf(n, lang)
% A number of combinations in words: '49.172 bileşim', '1 combination'.
if strcmp(lang, 'tr')
    s = [gbd.ui.fmt(n, 'tr') ' bileşim'];
else
    one = {' combinations', ' combination'};
    s = [gbd.ui.fmt(n, 'en') one{1 + (n == 1)}];
end
end

function s = setsOf(id, x, lang)
% The distinct sets of one stage a cause stopped, after its count, when the count has
% them (x.sets): ', 1,896 different ones in the first stage', ', birinci kademede 1.896 farklı
% bileşim'.
s = '';
stage = regexp(id, '^stage(\d)_', 'tokens', 'once');
if ~isfield(x, 'sets') || isempty(stage)
    return
end
if strcmp(lang, 'tr')
    s = sprintf(', %s %s farklı bileşim', gbd.arch.entries.stageName(stage{1}, 'tr', 'loc'), ...
        gbd.ui.fmt(x.sets, 'tr'));
else
    one = {'different ones', 'single one'};
    s = sprintf(', %s %s in the %s', gbd.ui.fmt(x.sets, 'en'), one{1 + (x.sets == 1)}, ...
        gbd.arch.entries.stageName(stage{1}, 'en'));
end
end

function w = causeWords(id)
% The words of cause id, {Turkish, English}; error gbd:arch:cause for an unknown one.
fixed = struct( ...
    'shaft',    {{'bir mil izin verilen en büyük çapta bile yeterli olmuyor', ...
                  'a shaft is not sufficient even at the largest allowed diameter'}}, ...
    'DN',       {{'bir ana rulman DN sınırını aşıyor', 'a main bearing exceeds the DN limit'}}, ...
    'critical', {{'bir mil kritik devrine fazla yakın dönüyor', 'a shaft runs too close to its critical speed'}}, ...
    'fit',      {{'bir dişlinin diş dibi dairesi milinin içinde kalıyor', ...
                  'the root circle of a gear lies inside its shaft'}}, ...
    'layout',   {{'hiçbir eksen kaçıklığı boşluk, açı ve fazlama kurallarını birlikte sağlamıyor', ...
                  'no axis offset meets the clearance, angle and phasing rules together'}}, ...
    'offset',   {{'boşluk, açı ve fazlama kurallarını sağlayan eksen kaçıklıkları istenen en küçük değerin altında kalıyor', ...
                  'the axis offsets that meet the clearance, angle and phasing rules are below the smallest one asked for'}}, ...
    'tip',      {{'bir dişlinin diş ucu, yanından geçtiği mile ya da rulmana c_min değerinden fazla yaklaşıyor', ...
                  'the tip of a gear comes nearer than c_min to a shaft or bearing that it passes'}});
stages = struct('stage1', {{'birinci kademede', 'in the first stage'}}, ...
    'stage2', {{'ikinci kademede', 'in the second stage'}}, 'stage', {{'kademede', 'in the stage'}});
criteria = struct( ...
    'gears', {{'dişlilerin emniyet katsayıları hiçbir modülde yetmiyor', ...
               'the safety factors of the gears are not sufficient with any module'}}, ...
    'gap', {{'planetler arasındaki boşluk hiçbir modülde yetmiyor', ...
             'the gap between the planets is not sufficient with any module'}}, ...
    'L10', {{'planet rulmanının ömrü hiçbir modülde yetmiyor', ...
             'the life of the planet bearing is not sufficient with any module'}}, ...
    's0', {{'planet rulmanının statik emniyeti hiçbir modülde yetmiyor', ...
            'the static safety factor of the planet bearing is not sufficient with any module'}}, ...
    'film', {{'planet yatağındaki yağ filmi hiçbir modülde yeterince kalın olmuyor', ...
              'the oil film of the planet bearing is not thick enough with any module'}}, ...
    'pressure', {{'planet yatağındaki ortalama basınç her modülde sınırı aşıyor', ...
                  'the mean pressure in the planet bearing is above its limit with every module'}}, ...
    'temperature', {{'planet yatağından çıkan yağ her modülde sınırdan sıcak', ...
                     'the oil leaving the planet bearing is hotter than its limit with every module'}});
if isfield(fixed, id)
    w = fixed.(id);
    return
end
tok = regexp(id, '^(\w+)_(gears|gap|L10|s0|film|pressure|temperature)$', 'tokens', 'once');
if isempty(tok) || ~isfield(stages, tok{1})
    error('gbd:arch:cause', 'Unknown cause "%s".', id);
end
[s, q] = deal(stages.(tok{1}), criteria.(tok{2}));
w = {[s{1} ' ' q{1}], [s{2} ' ' q{2}]};
end

function s = offsetAdvice(r, lang)
% What to do about offset_min_mm when the cause offset stops pairs, from the reading r of
% the largest offset that meets the rules of the layout (r.value) against the input
% (r.limit): the input by its label with its value, rounded up, and that offset,
% rounded down, as the value to decrease it to (the dictionary row cause_offset).
defs = gbd.params.definitions();
d = defs(strcmp({defs.id}, 'offset_min_mm'));
s = sprintf(gbd.ui.str('cause_offset', lang), d.(['label_' lang]), ...
    gbd.ui.fmt(r.limit, lang, 'Decimals', 2, 'Round', 'up'), ...
    gbd.ui.fmt(r.value, lang, 'Decimals', 2, 'Round', 'down'));
end

function [s, note] = onlyText(c, id, lang)
% Which limit of the plain planet bearing stands in the way, for the most frequent cause id
% ('stage1_pressure') of the count c: the sets each limit of that stage keeps out alone
% (c.<cause>.only: gbd.arch.select.countOnly), the most first, and what moves it; note, after
% the most frequent cause, that lifting its limit alone is not enough. Each with its space.
note = '';
T = gbd.ui.str(lang);
[stage, dominant] = deal(extractBefore(id, '_'), extractAfter(id, '_'));
q = {'temperature', 'pressure', 'film'};
q = q(cellfun(@(x) isfield(c, [stage '_' x]), q));
only = cellfun(@(x) c.([stage '_' x]).only, q, 'UniformOutput', false);
only = [only{:}];
input = struct('temperature', 'T_oil_out_C', 'pressure', 'p_plain_MPa', 'film', 'T_oil_in_C');
if ~any([only.n])
    s = [' ' T.cause_only_none];
    return
end
parts = {};
if ~strcmp(dominant, 'film') && only(strcmp(q, dominant)).n == 0
    note = [' ' sprintf(T.cause_only_not, inputName(input.(dominant), lang))];
end
[~, order] = sort([only.n], 'descend');
for j = order([only(order).n] > 0)
    text = T.cause_only;
    if only(j).n == 1
        text = T.cause_only_one;
    end
    r = only(j).best;
    round = {'up', 'down'};
    if strcmp(r.op, '>=')
        round = {'down', 'up'};
    end
    parts{end + 1} = sprintf(text, T.(['cause_only_in_' stage]), gbd.ui.fmt(only(j).n, lang), ...
        T.(['cause_only_q_' q{j}]), amount(r.value, round{1}), amount(r.limit, round{2})); %#ok<AGROW>
    move = T.cause_only_raise;
    if strcmp(q{j}, 'film')
        move = T.cause_only_cool;
    end
    parts{end + 1} = sprintf(move, inputName(input.(q{j}), lang)); %#ok<AGROW>
end
s = [' ' strjoin(parts, ' ')];

    function a = amount(x, way)
        % A value of the reading r with its unit; one without a unit with its symbol.
        a = gbd.ui.fmt(x, lang, 'Round', way);
        if strcmp(r.unit, '–')
            a = sprintf('%s = %s', r.name, a);
        else
            a = sprintf('%s %s', a, r.unit);
        end
    end
end

function s = inputName(id, lang)
% The label of the input id.
defs = gbd.params.definitions();
s = defs(strcmp({defs.id}, id)).(['label_' lang]);
end

function s = readingText(r, lang)
% A reading as the message gives it, in the language lang: 'giriş milinde n_f = 1,2 çıktı,
% en az 1,5 olmalı'; in English the shaft stands after the value.
shafts = struct('in', {{'giriş milinde ', ' on the input shaft'}}, 'mid', {{'ara milde ', ' on the intermediate shaft'}}, ...
    'prop', {{'pervane milinde ', ' on the propeller shaft'}});
[before, after] = deal('');
if ~isempty(r.shaft) && strcmp(lang, 'en')
    after = shafts.(r.shaft){2};
elseif ~isempty(r.shaft)
    before = shafts.(r.shaft){1};
end
least = strcmp(r.op, '>=');
if least
    [value, limit] = deal('down', 'up');
    text = gbd.ui.byLang(lang, '%s%s = %s%s%s çıktı, en az %s%s olmalı', '%s%s = %s%s%s, but it must be at least %s%s');
else
    [value, limit] = deal('up', 'down');
    text = gbd.ui.byLang(lang, '%s%s = %s%s%s çıktı, en çok %s%s olabilir', '%s%s = %s%s%s, but it may be at most %s%s');
end
unit = '';
if ~strcmp(r.unit, '–')
    unit = [' ' r.unit];
end
s = sprintf(text, before, r.name, gbd.ui.fmt(r.value, lang, 'Round', value), unit, after, ...
    gbd.ui.fmt(r.limit, lang, 'Round', limit), unit);
end
