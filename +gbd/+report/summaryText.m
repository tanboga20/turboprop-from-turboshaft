function [txt, rows] = summaryText(res, lang, numbers)
%SUMMARYTEXT Short text summary of a gbd.run result.
%   txt = gbd.report.summaryText(res, lang)            lang is 'tr' or 'en'
%   txt = gbd.report.summaryText(res, lang, numbers)   numbers 'lang' (default) or 'point'
%   [txt, rows] = gbd.report.summaryText(...)
%
%   For a successful run: the architecture (M1), the selected design (tooth counts,
%   modules, total mass), the lowest S_H and S_F of that design and the lightest mass
%   for each planet count N. A planet count without a design within the mass limit says
%   so. When res.ok is false the text is the message of the run in that language, as the
%   run wrote it. Every number carries its unit.
%   Numbers are written in the format of lang (gbd.ui.fmt: 78,7 kg in Turkish, 78.7 kg
%   in English), as the interface shows them; with numbers 'point' they have a decimal
%   point and no digit grouping in both languages, as in the HTML report (Review
%   Focus 4).
%   rows holds the lines as an n x 2 cell of {name, value}: a line of txt is
%   'name: value', or 'name:' when the value is '' (a heading). rows is empty (0 x 2)
%   when res.ok is false.
%   Errors: gbd:report:lang, gbd:report:numbers (numbers not 'lang' or 'point').

tr = strcmp(checkLang(lang), 'tr');          % gbd:report:lang unless 'tr' or 'en'
if nargin < 3
    numbers = 'lang';
end
if ~((ischar(numbers) && isrow(numbers)) || (isstring(numbers) && isscalar(numbers))) ...
        || ~any(strcmp(numbers, {'lang', 'point'}))
    error('gbd:report:numbers', 'numbers must be ''lang'' or ''point''.');
end
rows = cell(0, 2);
if ~res.ok
    if tr
        txt = res.message;
    else
        txt = res.message_en;
    end
    return
end
if strcmp(numbers, 'point')
    num = @(x, d) sprintf('%.*f', d, x);
else
    num = @(x, d) gbd.ui.fmt(x, char(lang), 'Decimals', d);
end

b = res.R.best;
t = b.t;
SH = min([b.s1.r.S_H, b.s2.S_H_sp, b.s2.S_H_ring]);
SF = min([b.s1.r.S_F1, b.s1.r.S_F2, b.s2.S_F_sun, b.s2.S_F_planet_sp, ...
    b.s2.S_F_planet_pr, b.s2.S_F_ring]);
teeth = sprintf('z1 = %d, z2 = %d, zs = %d, zp = %d, zr = %d, N = %d', t.z1, t.z2, t.zs, t.zp, t.zr, t.N);
modules = {num(b.s1.mn, 2), num(b.s2.m, 2)};
if tr
    rows = {
        'Mimari',                        'M1, ofset helisel birinci kademe + planet kademesi'
        'Seçilen dişli sayıları',        [teeth ' planet']
        'Modüller',                      sprintf('birinci kademe mn = %s mm, planet kademesi m = %s mm', modules{:})
        'Toplam kütle',                  sprintf('%s kg', num(b.mass.total, 1))
        'En düşük emniyet katsayıları',  sprintf('S_H = %s, S_F = %s (seçilen tasarım)', num(SH, 2), num(SF, 2))
        'Planet sayısına göre en hafif kütle', ''};
    none = 'kütle sınırı içinde tasarım yok';
else
    rows = {
        'Architecture',                  'M1, offset helical first stage + planetary stage'
        'Selected tooth counts',         [teeth ' planets']
        'Modules',                       sprintf('first stage mn = %s mm, planetary stage m = %s mm', modules{:})
        'Total mass',                    sprintf('%s kg', num(b.mass.total, 1))
        'Lowest safety factors',         sprintf('S_H = %s, S_F = %s (selected design)', num(SH, 2), num(SF, 2))
        'Lightest mass per planet count', ''};
    none = 'no design within the mass limit';
end
N = planetCounts(res.R);
for j = 1:numel(res.R.best_N)
    d = res.R.best_N{j};
    if isempty(d)
        rows(end + 1, :) = {sprintf('  N = %d', N(j)), none}; %#ok<AGROW>
    else
        rows(end + 1, :) = {sprintf('  N = %d', N(j)), sprintf('%s kg', num(d.mass.total, 1))}; %#ok<AGROW>
    end
end
lines = strcat(rows(:, 1), {': '}, rows(:, 2));
heading = cellfun(@isempty, rows(:, 2));
lines(heading) = strcat(rows(heading, 1), ':');
txt = strjoin(lines, newline);
end

function N = planetCounts(R)
% Planet counts in the order of R.best_N (the N list of the search inputs).
N = R.in.N_list;
end
