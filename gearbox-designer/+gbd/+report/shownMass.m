function M = shownMass(res, lang, numbers)
%SHOWNMASS The mass of a design as every page and report shows it, with the search estimate.
%   M = gbd.report.shownMass(res, lang) for the gbd.run result res of a design, lang 'tr' or
%   'en', is a struct of texts:
%     mass      the mass of the drawn parts, '73,74 kg' (gbd.arch.massOf)
%     estimate  the estimate the search compared the design by, with its difference from the
%               drawn parts in percent: '73,84 kg (%0,1 fazla)', '73.84 kg (0.1 % more)'
%     rows      2x2 cell {label, value}: the two under their names. A design that was not
%               weighed (an architecture run on its own) has only the estimate, one row
%   shownMass(res, lang, 'point') writes the numbers with a decimal point in both languages, as
%   gbd.report.summaryText does for the HTML report and the script.
%   What the mass leaves out is said by the notes of the pages (ui_card_note, pagedoc_mass_text).

L = res.R.best;
[drawn, weighed] = gbd.arch.massOf(L);
t = @(id) gbd.ui.str(id, lang);
num = @(x, d) gbd.ui.fmt(x, lang, 'Decimals', d);
if nargin > 2 && strcmp(numbers, 'point')
    num = @(x, d) sprintf('%.*f', d, x);
end
kg = @(x) [num(x, 2) ' kg'];
M = struct('mass', kg(drawn), 'estimate', kg(L.mass.total), 'rows', {{t('mass_search'), kg(L.mass.total)}});
if ~weighed
    return
end
pct = 100 * (L.mass.total / drawn - 1);
ways = {'less', 'same', 'more'};
way = ways{2 + sign(round(pct, 1))};
words = {num(L.mass.total, 2), percent(num(abs(pct), 1), lang)};
if strcmp(way, 'same')
    words = words(1);                       % this text has no place for the difference
end
M.estimate = sprintf(t(['mass_search_' way]), words{:});
M.rows = {t('sum_mass'), M.mass; t('mass_search'), M.estimate};
end

function s = percent(x, lang)
% The number x with the percent sign of lang.
s = gbd.ui.byLang(lang, ['%' x], [x ' %']);
end
