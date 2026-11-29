function [tr, en] = causes(code, counts, win)
%CAUSES Why the tooth sets of an architecture give no valid design: each cause with its count.
%   [tr, en] = gbd.arch.select.causes(code, counts, win)
%
%   The message of an architecture run whose tooth sets all fail in the sizing. code is
%   the architecture code ('M1'), win = [lo hi] its ratio window and counts a struct
%   with one field per cause, holding the number of tooth sets that cause stopped (each
%   set counted once, at the first step it fails). The causes this function words:
%     stage1    the first stage passes with no module of the list
%     stage2    the second stage passes with no module of the list
%     stage     the stage (of a one-stage architecture) passes with no module
%     shaft     no shaft diameter up to shaft_d_max
%     DN        the DN limit of a main bearing
%     critical  the critical speed margin of a shaft
%   tr (Turkish) and en (English) give the number of sets, then the causes that stopped
%   at least one set with their counts, the most frequent first (equal counts in the
%   order of the fields), and the window; the same numbers in the number format of each
%   language (gbd.ui.fmt; ratios with two decimals).
%   Error gbd:arch:cause for a field that is none of these causes.

words = struct( ...
    'stage1',   {{'birinci kademe hiçbir modülle geçmiyor (dişli emniyet katsayıları)', ...
                  'the first stage passes with no module (gear safety factors)'}}, ...
    'stage2',   {{'ikinci kademe hiçbir modülle geçmiyor (dişli emniyet katsayıları, planet rulmanı ya da planet boşluğu)', ...
                  'the second stage passes with no module (gear safety factors, planet bearing or planet gap)'}}, ...
    'stage',    {{'kademe hiçbir modülle geçmiyor (dişli emniyet katsayıları, planet rulmanı ya da planet boşluğu)', ...
                  'the stage passes with no module (gear safety factors, planet bearing or planet gap)'}}, ...
    'shaft',    {{'bir mil için en büyük çapa kadar uygun çap yok', ...
                  'a shaft finds no diameter up to the largest one'}}, ...
    'DN',       {{'bir ana rulmanda DN sınırı aşılıyor', 'a main bearing exceeds the DN limit'}}, ...
    'critical', {{'bir milde kritik hız payı sağlanmıyor', 'a shaft misses the critical speed margin'}});
ids = reshape(fieldnames(counts), 1, []);
unknown = setdiff(ids, fieldnames(words));
if ~isempty(unknown)
    error('gbd:arch:cause', 'Unknown cause "%s".', unknown{1});
end
n = cellfun(@(id) counts.(id), ids);
[~, k] = sort(n, 'descend');                % stable: equal counts keep the field order
k = k(n(k) > 0);
part = @(j, lang) sprintf('%s: %s', words.(ids{j}){j_lang(lang)}, gbd.ui.fmt(n(j), lang));
tr = sprintf(['%s: %s diş takımı bulundu, ancak hiçbiri geçerli bir tasarım vermedi. Nedenler ' ...
    '(takım sayısıyla): %s. İzinli oran aralığı (%s): %s – %s.'], code, gbd.ui.fmt(sum(n), 'tr'), ...
    strjoin(arrayfun(@(j) part(j, 'tr'), k, 'UniformOutput', false), '; '), code, ...
    two(win(1), 'tr'), two(win(2), 'tr'));
en = sprintf(['%s: %s tooth sets found, but none gives a valid design. Causes (with the number ' ...
    'of sets): %s. Allowed ratio range of %s: %s – %s.'], code, gbd.ui.fmt(sum(n), 'en'), ...
    strjoin(arrayfun(@(j) part(j, 'en'), k, 'UniformOutput', false), '; '), code, ...
    two(win(1), 'en'), two(win(2), 'en'));
end

function k = j_lang(lang)
k = 1 + strcmp(lang, 'en');
end

function s = two(x, lang)
% A ratio for a message: two decimals in the number format of lang.
s = gbd.ui.fmt(x, lang, 'Decimals', 2);
end
