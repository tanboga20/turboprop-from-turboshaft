function t = verdict(part, checks, names)
%VERDICT The answer of a strength calculation in a sentence or two, for its report.
%   t = gbd.calc.shared.verdict(part, checks, names) is {tr, en}:
%     'Mil yeterli. En zayıf yönü yorulma: gereken emniyetin 1,21 katını taşıyor.'
%     part     {tr, en}: what is judged, with a capital, 'Mil' / 'The shaft'
%     checks   the checks of the result (gbd.calc.check)
%     names    a row per check of the verdict, the main ones first:
%              {id, {tr, en}, kind}, the name of what the check looks at ('yorulma' /
%              'fatigue') and its kind: 'safety' for a safety factor, 'value' for any other
%              value against its limit, 'flag' for a rule that holds or not, whose numbers
%              say nothing to a reader; and 'main' or 'side' in a fourth cell ('main' by
%              default): a side check is named only when it fails
%   It names the check closest to its limit: the failed one that misses it by most, a failed
%   rule before any other, or, when
%   every check passes, the main one with the least reserve. The number is the value over a
%   least limit, or over a largest one. A check that is not evaluated leaves the question
%   open, and the sentence says so. The texts: data/strings/verdict.csv.

names(:, end + 1:4) = {'main'};
found = [];                                         % the reserve of each check, by its row
for k = 1:size(names, 1)
    c = checks(strcmp({checks.id}, names{k, 1}));
    if isempty(c)
        continue
    end
    r = struct('k', k, 'state', c(1).state, 'reserve', NaN, 'share', NaN, 'least', true);
    if ~strcmp(r.state, 'not_evaluated') && c(1).limit ~= 0 && ~strcmp(names{k, 3}, 'flag')
        ratio = c(1).value / c(1).limit;
        r.least = (c(1).value >= c(1).limit) == strcmp(r.state, 'pass');
        r.share = ratio;
        r.reserve = ratio;
        if ~r.least
            r.reserve = 1 / ratio;
        end
    end
    found = [found, r]; %#ok<AGROW>
end
bad = found(strcmp({found.state}, 'finding'));
open = found(strcmp({found.state}, 'not_evaluated'));
if ~isempty(bad)
    k = find(isnan([bad.reserve]), 1);              % a rule or a limit of zero: no share to give
    if isempty(k)
        [~, k] = min([bad.reserve]);
    end
    pick = bad(k);
    word = 'fail';
elseif ~isempty(open)
    t = gbd.calc.shared.say('verdict_open', lowerFirst(part), names{open(1).k, 2});
    return
else
    good = found(strcmp(names([found.k], 4).', 'main') & ~isnan([found.reserve]));
    [~, k] = min([good.reserve]);
    pick = good(k);
    word = 'pass';
end
if isempty(pick) || isnan(pick.share)
    t = gbd.calc.shared.say(['verdict_' word], part);
    if ~isempty(pick)
        t = gbd.calc.shared.say(['verdict_' word '_plain'], part, names{pick.k, 2});
    end
    return
end
kind = names{pick.k, 3};
if ~pick.least
    kind = 'most';
end
number = gbd.calc.shared.short(pick.share, 1);
if strcmp(kind, 'most') && pick.share <= 1
    number = gbd.calc.shared.short(100 * pick.share, 100);
end
t = gbd.calc.shared.say(['verdict_' word '_' kind], part, names{pick.k, 2}, number);
end

function t = lowerFirst(t)
% 'The shaft' inside a sentence: 'the shaft'; the Turkish name stays at the start.
t{2} = [lower(t{2}(1)) t{2}(2:end)];
end
