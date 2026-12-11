function [tr, en] = emptyMessage(D, why, lim, pruned)
%EMPTYMESSAGE Why no valid design passes the limits of the selection, with the numbers.
%   [tr, en] = gbd.arch.select.emptyMessage(D, why, lim)
%   [tr, en] = gbd.arch.select.emptyMessage(D, why, lim, pruned)
%
%   The message of a run whose selection is left without a design
%   (gbd.arch.select.pick: D the valid designs with their keys, why the number each
%   filter removed, lim the limits). tr (Turkish) and en (English) carry the same
%   numbers, each in the number format of its language (gbd.ui.fmt). The input m_max_kg
%   is named by its label with its symbol ('the gearbox mass limit m_max', 'dişli kutusu
%   kütle üst sınırı m_max'; gbd.params.definitions), never by its id.
%   When the mass limit removed every design, the message says that the mass limit
%   cannot be met: the number of designs it removed, m_max_kg against the lightest
%   valid design, and how many of these designs the later limits remove too, each a
%   limit that removes at least one: the pitch line speed limit (a stage above its
%   v_max) and, when offset_min_mm is given, the minimum axis offset (a design with an
%   axis offset below it); then what to do.
%   Otherwise it names each filter that removed a design with that number, in the order
%   of the filters, and for each of them a number that shows how far the limit is. The
%   number is taken among the designs the filters before it left, as only they can be
%   reached by relaxing it, and the text names that set:
%     mass     the lightest mass of all the valid designs [kg] beside m_max_kg
%     plv      the smallest v/v_max among the designs within the mass limit that the
%              pitch line speed limit removed (v/v_max > 1), each taken at its worst
%              stage, with the pitch line speed v and the limit v_max of that stage
%              [m/s]: the design nearest to the limit
%     offset   the largest axis offset among the designs within the mass and pitch line
%              speed limits [mm] (two decimals) beside offset_min_mm
%   m_max_kg and the lightest mass have two decimals, rounded to the nearest (a typed
%   78.511 reads 78,51). Only when the two would then read equal are they rounded apart,
%   so that their order reads right: below the lightest mass the limit is rounded down
%   and the lightest up (78,5195 against 78,51973 reads 78,51 against 78,52), at or above
%   it the other way round.
%   With exactly one valid design the mass message has its own wording: the limit
%   removed the one valid design, that design's mass, and the later limits it fails
%   too, without counts; with one valid design evaluated and pairs pruned, it says that
%   the limit removed the one valid design evaluated and words the later limits that
%   design fails as for one valid design.
%   pruned (optional; gbd.arch.select.apply) is what a pruned search left unevaluated, a
%   struct with n and noun (gbd.arch.select.causes). With n > 0, D holds the designs the
%   search evaluated: the counts of the message are said to be over those designs, and
%   the message names the n left unevaluated and why (the lower bound of the mass of each
%   lay above the larger of the mass limit and the mass of the lightest valid design
%   found so far, or above the band of its group; gbd.arch.select.prunedSearch). The
%   lightest valid design is always evaluated, so its mass is that of every valid design.
%   An architecture run gives it as the message of the checks that these filters fail:
%   m_total <= m_max of the mass entry, v <= v_max of a stage entry and n_keep >= 1 of
%   the select entry (gbd.arch.select.apply).

if nargin < 4 || isempty(pruned) || pruned.n == 0
    pruned = [];
end
keys = reshape([D.key], 1, []);
n = numel(keys);
% the worst stage of each design; then, among the designs within the mass limit that
% the pitch line speed limit removed, the one nearest to that limit, and among those
% within both limits the largest offset (each set holds a design when its filter
% removed one)
worst = arrayfun(@(k) find(k.v ./ k.v_max == max(k.v ./ k.v_max), 1), keys);
ratio = arrayfun(@(k, j) k.v(j) / k.v_max(j), keys, worst);
a = [keys.offset];
in_mass = [keys.mass] <= lim.m_max;
in_plv = in_mass & ratio <= 1;
below = ~isnan(lim.offset_min) & ~isnan(a) & a < lim.offset_min;   % the offset rule of pick
[r_min, v, v_max, a_max] = deal(NaN);
if any(in_mass & ~in_plv)
    from = find(in_mass & ~in_plv);
    [r_min, j] = min(ratio(from));
    k_v = from(j);
    [v, v_max] = deal(keys(k_v).v(worst(k_v)), keys(k_v).v_max(worst(k_v)));
end
if any(in_plv)
    a_max = max(a(in_plv));
end
later = [nnz(ratio > 1), nnz(below)];       % the designs the later limits remove as well
tr = message('tr');
en = message('en');

    function s = message(lang)
        num = @(x) gbd.ui.fmt(x, lang);
        [m_max, lightest] = masses(lim.m_max, min([keys.mass]), lang);
        tr_ = strcmp(lang, 'tr');
        if why.mass == n
            s = massMessage(n, m_max, lightest, later, tr_, num, pruned);
            return
        end
        parts = {};
        if why.mass > 0
            if tr_
                parts{end + 1} = sprintf(['kütle sınırı %s tasarımı eledi (dişli kutusu kütle üst sınırı m_max = %s kg; en hafif ' ...
                    'geçerli tasarım %s kg)'], num(why.mass), m_max, lightest);
            else
                parts{end + 1} = sprintf(['the mass limit removed %s (the gearbox mass limit m_max = %s kg; the lightest ' ...
                    'valid design is %s kg)'], num(why.mass), m_max, lightest);
            end
        end
        if why.plv > 0
            if tr_
                parts{end + 1} = sprintf(['çevre hızı sınırı %s tasarımı eledi (kütle sınırı içinde bu sınırın ' ...
                    'eledikleri arasında sınıra en yakın olanında v = %s m/s, v_max = %s m/s, v/v_max = %s)'], ...
                    num(why.plv), num(v), num(v_max), gbd.ui.fmt(r_min, lang, 'Decimals', 2));
            else
                parts{end + 1} = sprintf(['the pitch line speed limit removed %s (among the designs ' ...
                    'within the mass limit that it removed, the nearest to it has v = %s m/s, v_max = %s m/s, ' ...
                    'v/v_max = %s)'], num(why.plv), num(v), num(v_max), gbd.ui.fmt(r_min, lang, 'Decimals', 2));
            end
        end
        if why.offset > 0
            if tr_
                parts{end + 1} = sprintf(['en küçük eksen kaçıklığı %s tasarımı eledi (offset_min_mm = %s mm; ' ...
                    'kütle ve çevre hızı sınırları içindeki tasarımlarda en büyük eksen kaçıklığı %s mm)'], ...
                    num(why.offset), gbd.ui.fmt(lim.offset_min, lang, 'Decimals', 2), ...
                    gbd.ui.fmt(a_max, lang, 'Decimals', 2));
            else
                parts{end + 1} = sprintf(['the minimum axis offset removed %s (offset_min_mm = %s mm; ' ...
                    'the largest axis offset among the designs within the mass and pitch line speed ' ...
                    'limits is %s mm)'], num(why.offset), gbd.ui.fmt(lim.offset_min, lang, 'Decimals', 2), ...
                    gbd.ui.fmt(a_max, lang, 'Decimals', 2));
            end
        end
        if tr_
            s = sprintf(['Seçim sınırlarından geçen tasarım yok: %s%s geçerli tasarımdan %s%s. ' ...
                'Tasarımları eleyen sınırı gevşetin ya da girdileri değiştirin.'], evaluated(pruned, 'tr'), ...
                num(n), strjoin(parts, '; '), notEvaluated(pruned, 'tr'));
        else
            s = sprintf(['No design passes the limits of the selection: of %s valid designs%s, %s%s. ' ...
                'Relax the limit that removes them or change the inputs.'], num(n), evaluated(pruned, 'en'), ...
                strjoin(parts, '; '), notEvaluated(pruned, 'en'));
        end
    end
end

function s = evaluated(pruned, lang)
% The word that makes a count one of the designs evaluated, when a search pruned.
s = '';
if ~isempty(pruned)
    s = gbd.ui.byLang(lang, 'değerlendirilen ', ' evaluated');
end
end

function s = notEvaluated(pruned, lang)
% The candidates a pruned search left unevaluated, and why, after a semicolon.
s = '';
if isempty(pruned)
    return
end
num = gbd.ui.fmt(pruned.n, lang);
if strcmp(lang, 'tr')
    s = sprintf(['; %s %s değerlendirilmedi: her birinin kütle alt sınırı kütle sınırının ve o ana dek ' ...
        'bulunan en hafif geçerli tasarımın kütlesinin büyüğünü ya da grubunun bandını aşıyordu'], num, ...
        pruned.noun.tr);
else
    words = {pruned.noun.en, 'were'; pruned.noun.en_one, 'was'};
    k = 1 + (pruned.n == 1);
    s = sprintf(['; %s %s %s not evaluated: the lower bound of the mass of each lay above the larger of ' ...
        'the mass limit and the mass of the lightest valid design found so far, or above the band of its ' ...
        'group'], num, words{k, 1}, words{k, 2});
end
end

function s = massMessage(n, m_max, lightest, later, tr, num, pruned)
% The message when the mass limit removed all n valid designs, with m_max_kg and the
% lightest mass as text and the numbers of these designs that the pitch line speed
% limit and the minimum axis offset remove too (later; a limit left out at 0); in
% Turkish when tr, else in English, the counts written by num. One valid design has its
% own wording (oneMassMessage). pruned: the candidates a pruned search left unevaluated
% ([] for none), whose count and reason follow the counts; one design evaluated keeps
% the later limits of oneMassMessage (laterOfOne).
if n == 1 && isempty(pruned)
    s = oneMassMessage(m_max, lightest, later, tr);
    return
end
lang = 'en';
if tr
    lang = 'tr';
end
if tr
    all_ = sprintf('%s%s geçerli tasarımın hepsini', evaluated(pruned, 'tr'), num(n));
    if n == 1
        all_ = 'değerlendirilen tek geçerli tasarımı';
    end
    items = {};
    if later(1) > 0
        items{end + 1} = sprintf('%s tasarım çevre hızı sınırını da aşıyor', num(later(1)));
    end
    if later(2) > 0
        items{end + 1} = sprintf('%s tasarım en küçük eksen kaçıklığının da altında kalıyor', num(later(2)));
    end
    too = '';
    if ~isempty(items)
        too = ['; bunlardan ' strjoin(items, ' ve ')];
    end
    if n == 1
        too = laterOfOne(later, true);
    end
    s = sprintf(['Kütle sınırı sağlanamıyor: sınır %s eledi (dişli kutusu kütle üst sınırı m_max = %s kg; en hafif geçerli tasarım ' ...
        '%s kg)%s%s. Sınırın altında geçerli tasarım yok; dişli kutusu kütle üst sınırını artırın ya da girdileri ' ...
        'değiştirin (kütle modeli kabadır, mass adımına bakın).'], all_, m_max, lightest, too, ...
        notEvaluated(pruned, lang));
    return
end
all_ = sprintf('all %s valid designs%s', num(n), evaluated(pruned, 'en'));
if n == 1
    all_ = sprintf('the one valid design%s', evaluated(pruned, 'en'));
end
items = {};
verb = {'exceeds', 'exceed'; 'is', 'are'};
if later(1) > 0
    items{end + 1} = sprintf('%s of them also %s the pitch line speed limit', num(later(1)), ...
        verb{1, 1 + (later(1) > 1)});
end
if later(2) > 0
    items{end + 1} = sprintf('%s of them %s also below the minimum axis offset', num(later(2)), ...
        verb{2, 1 + (later(2) > 1)});
end
too = '';
if ~isempty(items)
    too = ['; ' strjoin(items, ' and ')];
end
if n == 1
    too = laterOfOne(later, false);
end
s = sprintf(['The mass limit cannot be met: it removed %s (the gearbox mass limit m_max = %s kg; the lightest valid ' ...
    'design is %s kg)%s%s. No valid design is within the limit; raise the gearbox mass limit or change the inputs ' ...
    '(the mass model is rough, see the mass step).'], all_, m_max, lightest, too, notEvaluated(pruned, lang));
end

function s = oneMassMessage(m_max, mass, later, tr)
% The message when the mass limit removed the one valid design, of mass mass, with
% m_max_kg and that mass as text and the later limits (later > 0) the design fails too;
% in Turkish when tr, else in English.
too = laterOfOne(later, tr);
if tr
    s = sprintf(['Kütle sınırı sağlanamıyor: sınır tek geçerli tasarımı eledi (dişli kutusu kütle üst sınırı m_max = %s kg; ' ...
        'bu tasarım %s kg)%s. Sınırın altında geçerli tasarım yok; dişli kutusu kütle üst sınırını artırın ya da ' ...
        'girdileri değiştirin (kütle modeli kabadır, mass adımına bakın).'], m_max, mass, too);
    return
end
s = sprintf(['The mass limit cannot be met: it removed the one valid design (the gearbox mass limit m_max = %s kg; ' ...
    'that design is %s kg)%s. No valid design is within the limit; raise the gearbox mass limit or change the ' ...
    'inputs (the mass model is rough, see the mass step).'], m_max, mass, too);
end

function s = laterOfOne(later, tr)
% The later limits (later > 0) the one valid design fails too, after a semicolon, in
% Turkish when tr, else in English; '' when it fails none.
s = '';
if ~any(later > 0)
    return
end
if tr
    items = {'çevre hızı sınırını da aşıyor', 'en küçük eksen kaçıklığının da altında kalıyor'};
    s = ['; tasarım ' strjoin(items(later > 0), ' ve ')];
else
    items = {'exceeds the pitch line speed limit', 'is below the minimum axis offset'};
    s = ['; the design also ' strjoin(items(later > 0), ' and ')];
end
end

function [m_max, lightest] = masses(limit, lightest, lang)
% m_max_kg and the lightest valid mass with two decimals in the format of lang, each
% rounded to the nearest; when the two would then read equal, rounded apart in the
% order they stand: a limit below the lightest down and the lightest up, else the limit
% up and the lightest down.
m_max = gbd.ui.fmt(limit, lang, 'Decimals', 2);
shown = gbd.ui.fmt(lightest, lang, 'Decimals', 2);
if ~strcmp(m_max, shown)
    lightest = shown;
    return
end
direction = {'up', 'down'};
if limit < lightest
    direction = fliplr(direction);
end
m_max = gbd.ui.fmt(limit, lang, 'Decimals', 2, 'Round', direction{1});
lightest = gbd.ui.fmt(lightest, lang, 'Decimals', 2, 'Round', direction{2});
end
