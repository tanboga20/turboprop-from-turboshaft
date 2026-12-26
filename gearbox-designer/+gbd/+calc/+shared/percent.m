function t = percent(p)
%PERCENT A probability as a text for a sentence that says "percent" itself.
%   t = gbd.calc.shared.percent(p) is {tr, en}: the probability p, 0 to 1, in whole percent, and
%   'less than 1' or 'more than 99' at the ends, where the tests behind such a number say no more.
%   The Turkish text follows the word "yüzde". Texts: data/strings/film.csv.

if p < 0.01
    t = gbd.calc.shared.say('film_share_low');
elseif p > 0.99
    t = gbd.calc.shared.say('film_share_high');
else
    t = {gbd.ui.fmt(round(100 * p), 'tr'), gbd.ui.fmt(round(100 * p), 'en')};
end
end
