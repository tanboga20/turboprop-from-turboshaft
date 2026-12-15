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
%     <stage>_L10    ... the mission life of its planet bearing (L_10,mis)
%     <stage>_s0     ... the static safety of its planet bearing (s_0)
%     shaft          a shaft finds no diameter up to the largest one (shaft_d_max)
%     DN             a main bearing exceeds the DN limit
%     critical       a shaft misses the critical speed margin
%     fit            a gear's root circle leaves too thin a hub wall on its shaft
%                    (gbd.arch.layout.gearFit: h_hub >= h_rim)
%     layout         no axis offset meets the clearance, angle and phasing rules of
%                    the layout (gbd.arch.m3.offset), a cause without a reading
%     offset         an axis offset meets these rules, but none at or above the input
%                    offset_min_mm; its reading is the largest offset that meets them
%                    (value) against offset_min_mm (limit) [mm]
%     tip            a tip comes nearer than c_min modules to a shaft or bearing that
%                    it passes (gbd.arch.m3.run: an idler's gear or pinion, the output
%                    gear against the input shaft's front bearing)
%   with <stage> stage1 or stage2 (the first or the second stage) or stage (the stage of
%   a one-stage architecture). tr (Turkish) and en (English) give the number of sets,
%   then the causes that stopped at least one set with their counts, the most frequent
%   first (equal counts in the order of the fields), then the best value the most
%   frequent cause reaches against its limit: the shaft in words when the reading has
%   one, the check with its value and its limit, each rounded away from the other (the
%   value down and the limit up below a lower limit, the other way round above an upper
%   one), so that the value never reads as meeting the limit; then the window as the
%   screening writes it (gbd.arch.windowText). The same numbers in the number format of
%   each language (gbd.ui.fmt).
%   A count of the cause offset adds, whichever cause is the most frequent, what to do
%   about the input, as the conflict messages of the inputs say it: the input by its
%   label (gbd.params.definitions) with its value, once (never by
%   its id, as no message of the app shows a parameter id), the direction and the
%   bound, at most the largest axis offset that meets the rules of the layout (the
%   dictionary row cause_offset of data/strings.csv; the value and the offset with two
%   decimals, the offset rounded down, so that a value entered as shown is reached, the
%   value rounded up). Its best value is that sentence, not the reading.
%   noun (optional) names what the counts count when they are not tooth sets: a struct
%   with tr (Turkish, 'takım çifti'), en and en_one (English, plural and singular: 'pairs
%   of tooth sets', 'pair of tooth sets'), by_tr and by_en (the heading of the counts:
%   'çift sayısıyla', 'with the number of pairs'); gbd.arch.m2.run and gbd.arch.m3.run
%   count pairs of the sets of their two stages. A cause of one stage (<stage>_*) whose
%   count has the field
%   sets, the distinct sets of that stage it stopped, adds them after its count
%   ('49,172 (1,896 first-stage sets)'), so that the message meets the counts of the
%   trace. A total of one is counted in the singular (en_one).
%   Error gbd:arch:cause for a field that is none of these causes.

if nargin < 4 || isempty(noun)
    noun = struct('tr', 'diş takımı', 'en', 'tooth sets', 'en_one', 'tooth set', 'by_tr', 'takım sayısıyla', ...
        'by_en', 'with the number of sets');
end
ids = reshape(fieldnames(c), 1, []);
words = cellfun(@causeWords, ids, 'UniformOutput', false);
n = cellfun(@(id) c.(id).n, ids);
[~, k] = sort(n, 'descend');                % stable: equal counts keep the field order
k = k(n(k) > 0);
best = {'', ''};
if ~isempty(k) && ~isempty(c.(ids{k(1)}).best) && ~strcmp(ids{k(1)}, 'offset')
    r = c.(ids{k(1)}).best;
    best = {sprintf(' Baskın nedenin en iyi değeri: %s.', readingText(r, 'tr')), ...
        sprintf(' Best value of the dominant cause: %s.', readingText(r, 'en'))};
end
if isfield(c, 'offset') && c.offset.n > 0
    best = cellfun(@(s, lang) [s ' ' offsetAdvice(c.offset.best, lang)], best, {'tr', 'en'}, ...
        'UniformOutput', false);
end
part = @(j, lang) sprintf('%s: %s%s', words{j}{1 + strcmp(lang, 'en')}, gbd.ui.fmt(n(j), lang), ...
    setsOf(ids{j}, c.(ids{j}), lang));
tr = sprintf(['%s: %s %s bulundu, ancak hiçbiri geçerli bir tasarım vermedi. Nedenler ' ...
    '(%s): %s.%s İzinli oran aralığı (%s): %s.'], code, gbd.ui.fmt(sum(n), 'tr'), noun.tr, noun.by_tr, ...
    strjoin(arrayfun(@(j) part(j, 'tr'), k, 'UniformOutput', false), '; '), best{1}, code, ...
    gbd.arch.windowText(win, 'tr'));
counted = noun.en;
if sum(n) == 1
    counted = noun.en_one;
end
en = sprintf(['%s: %s %s found, but none gives a valid design. Causes (%s): %s.%s Allowed ratio ' ...
    'range of %s: %s.'], code, gbd.ui.fmt(sum(n), 'en'), counted, noun.by_en, ...
    strjoin(arrayfun(@(j) part(j, 'en'), k, 'UniformOutput', false), '; '), best{2}, code, ...
    gbd.arch.windowText(win, 'en'));
end

function s = setsOf(id, x, lang)
% The distinct sets of one stage a cause stopped, after its count, when the count has
% them (x.sets): ' (1,896 first-stage sets)', ' (birinci kademenin 1.896 takımı)'.
s = '';
stage = regexp(id, '^stage(\d)_', 'tokens', 'once');
if ~isfield(x, 'sets') || isempty(stage)
    return
end
if strcmp(lang, 'tr')
    s = sprintf(' (%s %s takımı)', gbd.arch.entries.stageName(stage{1}, 'tr', 'gen'), gbd.ui.fmt(x.sets, 'tr'));
else
    one = {' sets', ' set'};
    s = sprintf(' (%s %s-stage%s)', gbd.ui.fmt(x.sets, 'en'), extractBefore(gbd.arch.entries.stageName(stage{1}, ...
        'en'), ' stage'), one{1 + (x.sets == 1)});
end
end

function w = causeWords(id)
% The words of cause id, {Turkish, English}; error gbd:arch:cause for an unknown one.
fixed = struct( ...
    'shaft',    {{'bir mil için en büyük çapa kadar uygun çap yok', 'a shaft finds no diameter up to the largest one'}}, ...
    'DN',       {{'bir ana rulmanda DN sınırı aşılıyor', 'a main bearing exceeds the DN limit'}}, ...
    'critical', {{'bir milde kritik hız payı sağlanmıyor', 'a shaft misses the critical speed margin'}}, ...
    'fit',      {{'bir dişlinin dip dairesi milinin üstünde h_rim derinliğinde bir göbek duvarı bırakmıyor', ...
                  'a gear''s root circle leaves no hub wall of depth h_rim over its shaft'}}, ...
    'layout',   {{'boşluk, açı ve fazlama kurallarını sağlayan bir eksen kaçıklığı yok', ...
                  'no axis offset meets the clearance, angle and phasing rules'}}, ...
    'offset',   {{'boşluk, açı ve fazlama kurallarını sağlayan eksen kaçıklıkları en küçük eksen kaçıklığının altında', ...
                  'the axis offsets that meet the clearance, angle and phasing rules lie below the minimum axis offset'}}, ...
    'tip',      {{'bir dişlinin diş başıyla yanından geçen mil ya da rulman arasında c_min boşluk kalmıyor', ...
                  'a gear''s tip comes nearer than c_min to a shaft or bearing that it passes'}});
stages = struct('stage1', {{'birinci kademe', 'the first stage'}}, ...
    'stage2', {{'ikinci kademe', 'the second stage'}}, 'stage', {{'kademe', 'the stage'}});
criteria = struct('gears', {{'dişli emniyet katsayıları', 'gear safety factors'}}, ...
    'gap', {{'planet boşluğu', 'planet gap'}}, 'L10', {{'planet rulmanı ömrü', 'planet bearing life'}}, ...
    's0', {{'planet rulmanı statik emniyeti', 'planet bearing static safety'}});
if isfield(fixed, id)
    w = fixed.(id);
    return
end
tok = regexp(id, '^(\w+)_(gears|gap|L10|s0)$', 'tokens', 'once');
if isempty(tok) || ~isfield(stages, tok{1})
    error('gbd:arch:cause', 'Unknown cause "%s".', id);
end
[s, q] = deal(stages.(tok{1}), criteria.(tok{2}));
w = {sprintf('%s hiçbir modülle geçmiyor (%s)', s{1}, q{1}), sprintf('%s passes with no module (%s)', s{2}, q{2})};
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

function s = readingText(r, lang)
% A reading as the message gives it, in the language lang.
shafts = struct('in', {{'giriş mili', 'input shaft'}}, 'mid', {{'ara mil', 'intermediate shaft'}}, ...
    'prop', {{'pervane mili', 'propeller shaft'}});
if strcmp(r.op, '>=')
    [value, limit, rel] = deal('down', 'up', '<');
else
    [value, limit, rel] = deal('up', 'down', '>');
end
unit = '';
if ~strcmp(r.unit, '–')
    unit = [' ' r.unit];
end
s = sprintf('%s = %s%s %s %s%s', r.name, gbd.ui.fmt(r.value, lang, 'Round', value), unit, rel, ...
    gbd.ui.fmt(r.limit, lang, 'Round', limit), unit);
if ~isempty(r.shaft)
    s = [shafts.(r.shaft){1 + strcmp(lang, 'en')} ', ' s];
end
end
