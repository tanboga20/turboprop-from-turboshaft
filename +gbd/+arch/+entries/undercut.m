function c = undercut(lang, alpha, ranges, design)
%UNDERCUT What the guide says about undercut teeth: the limit, the search ranges below it, the design.
%   c = gbd.arch.entries.undercut(lang, alpha, ranges, design)
%
%   A gear without profile shift (x = 0), cut by the ISO 53 A rack (addendum 1·m) at the
%   normal pressure angle alpha [deg], is free of undercut from the tooth count
%   z_min = 2/sin²(alpha) on: 17.1 at 20°, so a gear of 17 teeth or fewer is undercut, 17
%   marginally, and one of 18 or more is not. c is a cell row of texts in lang ('tr' or
%   'en'): the limit, with its numbers; for each search range of ranges (an nx2 cell of a
%   tooth symbol and the lower end of its search range, {'z_p', 15}) that starts at or
%   below the largest undercut count, which of its counts are undercut and that the search
%   still accepts them; and, when design (an nx2 cell of a tooth symbol and the count of
%   the design, {'z_s', 39; 'z_p', 31}) is given, whether the design's teeth are undercut.
%   Either cell may be empty (cell(0, 2)): teeth.rules states the limit and the ranges
%   (gbd.arch.m1.run, gbd.arch.m4.run), a stage entry the design.

zmin = 2 / sind(alpha)^2;
top = floor(zmin);                           % the largest undercut tooth count
if abs(zmin - round(zmin)) < 1e-9
    top = round(zmin) - 1;
end
f = @(x) gbd.ui.fmt(x, lang);
c = cell(1, 0);
if ~isempty(ranges)
    c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Profil kaydırması olmayan (x = 0) bir dişlinin alttan kesilme ' ...
        'sınırı α_n = %s°''de z_min = 2/sin²(α_n) = %s: en çok %d dişli bir dişli alttan kesilir (%d dişte ' ...
        'sınırda), en az %d dişli olan kesilmez.'], ['A gear without profile shift (x = 0) is free of ' ...
        'undercut at α_n = %s° from z_min = 2/sin²(α_n) = %s teeth on: a gear of %d teeth or fewer is ' ...
        'undercut (%d marginally), one of %d or more is not.']), f(alpha), ...
        gbd.ui.fmt(zmin, lang, 'Significant', 3), top, top, top + 1);
end
for r = 1:size(ranges, 1)
    [z, lo] = ranges{r, :};
    if lo > top
        continue
    end
    if lo == top
        c{end + 1} = sprintf(gbd.ui.byLang(lang, ['%s aralığının alt ucu %d: bu diş sayısı sınırdadır; arama ' ...
            'onu kabul eder.'], 'The range of %s starts at %d, which is marginal; the search accepts it.'), ...
            z, lo); %#ok<AGROW>
    else
        c{end + 1} = sprintf(gbd.ui.byLang(lang, ['%s aralığının alt ucu %d: %d–%d dişli olanlar alttan ' ...
            'kesiktir; arama onları yine de kabul eder.'], ['The range of %s starts at %d: those of %d–%d ' ...
            'teeth are undercut; the search still accepts them.']), z, lo, lo, top); %#ok<AGROW>
    end
end
if ~isempty(design)
    teeth = strjoin(arrayfun(@(r) sprintf('%s = %d', design{r, 1}, design{r, 2}), 1:size(design, 1), ...
        'UniformOutput', false), ', ');
    under = design([design{:, 2}] <= top, 1);
    if isempty(under)
        c{end + 1} = sprintf(gbd.ui.byLang(lang, 'Bu tasarımda %s: hepsi en az %d dişlidir, alttan kesilmez.', ...
            'This design has %s: each of at least %d teeth, none undercut.'), teeth, top + 1);
    else
        c{end + 1} = sprintf(gbd.ui.byLang(lang, 'Bu tasarımda %s; alttan kesik olan: %s (sınır z_min = %s).', ...
            'This design has %s; undercut: %s (the limit z_min = %s).'), teeth, strjoin(under, ', '), ...
            gbd.ui.fmt(zmin, lang, 'Significant', 3));
    end
end
end
