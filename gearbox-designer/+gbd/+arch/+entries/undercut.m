function c = undercut(lang, alpha, ranges, design)
%UNDERCUT What the guide says about undercut teeth: the limit, the search ranges below it, the design.
%   c = gbd.arch.entries.undercut(lang, alpha, ranges, design)
%
%   A gear without profile shift (x = 0), cut by the ISO 53 A rack (addendum 1·m_n), is
%   free of undercut from the tooth count z_min on. A spur gear: z_min = 2/sin²α_n, 17.1
%   at α_n = 20°. A helical gear of helix angle β is judged in its transverse section,
%   a spur gear of the transverse pressure angle α_t, tan α_t = tan α_n/cos β, and of
%   the addendum cos β in transverse modules: z_min = 2·cos β/sin²α_t, 15.5 at β = 15°.
%   A gear of the largest count below z_min is marginally undercut (17 for a spur gear
%   at 20°), one of fewer teeth is undercut, and z_min rounded up is free. Source: Dudley's
%   Handbook of Practical Gear Design and Manufacture, section 9.1.2 (the spur limit,
%   and the smallest profile shift without undercut, from which the helical limit
%   follows with x = 0); the guide's limit sentences cite it.
%   alpha is the normal pressure angle α_n [deg]. ranges is an nx3 cell of a tooth
%   symbol, the lower end of its search range and the helix angle of its gear [deg], 0
%   for a spur gear ({'z_p', 15, 0}); design an nx3 cell of a tooth symbol, the count of
%   the design and its helix angle ({'z_s', 39, 0; 'z_p', 31, 0}). Either may be empty
%   (cell(0, 3)). c is a cell row of texts in lang ('tr' or 'en'): what undercut is and the
%   limit of each helix angle the ranges hold, with its numbers; for the ranges that start
%   at or below their largest undercut count, which counts are undercut (ranges of the same
%   start and the same largest undercut count in one text, their names joined "a, b and c")
%   and that the search still accepts them; and whether the design's teeth are
%   undercut. teeth.rules states the limit and the ranges (gbd.arch.m0.run,
%   gbd.arch.m1.run, gbd.arch.m3.run, gbd.arch.m4.run), a stage entry the design.

f = @(x) gbd.ui.fmt(x, lang);
c = cell(1, 0);
betas = unique(cell2mat(ranges(:, 3)), 'stable');
head = gbd.ui.byLang(lang, 'Diş sayısı çok azsa kesici, dişin dibini oyar. Buna alttan kesilme denir. ', ...
    'With too few teeth the cutter hollows out the root of the tooth. This is called undercut. ');
for b = reshape(betas, 1, [])
    [zmin, top] = limit(alpha, b);
    z = gbd.ui.fmt(zmin, lang, 'Significant', 3);
    tail = sprintf(gbd.ui.byLang(lang, ['En çok %d dişli olan alttan kesilir, %d dişte kesilme çok azdır. En az %d ' ...
        'dişli olan kesilmez.'], ['A gear of %d teeth or fewer is undercut, at %d teeth only slightly. A gear of %d ' ...
        'teeth or more is not.']), top, top, top + 1);
    if b == 0
        s = sprintf(gbd.ui.byLang(lang, 'Profil kaydırması olmayan düz bir dişlide sınır %s diştir (α_n = %s°, %s). ', ...
            'For a spur gear without profile shift the limit is %s teeth (α_n = %s°, %s). '), z, f(alpha), source(lang));
        relation = ['z_min = 2/sin²(α_n) = ' z];
    else
        s = sprintf(gbd.ui.byLang(lang, ['Helisel bir dişli, alın kesitindeki eşdeğer düz dişliyle değerlendirilir. ' ...
            'Profil kaydırması yoksa sınır %s diştir (β = %s°, %s). '], ['A helical gear is judged by the equivalent spur ' ...
            'gear of its transverse section. Without profile shift the limit is %s teeth (β = %s°, %s). ']), z, f(b), ...
            source(lang));
        relation = ['tan(α_t) = tan(α_n)/cos(β),  z_min = 2·cos(β)/sin²(α_t) = ' z];
    end
    c{end + 1} = gbd.trace.guideItem([head s tail], relation); %#ok<AGROW
    head = '';                              % what undercut is, once
end
% the ranges that start at or below their largest undercut count, grouped by their start
% and that count
low = false(1, size(ranges, 1));
tops = zeros(1, size(ranges, 1));
for r = 1:size(ranges, 1)
    [~, tops(r)] = limit(alpha, ranges{r, 3});
    low(r) = ranges{r, 2} <= tops(r);
end
starts = reshape(cell2mat(ranges(:, 2)), 1, []);
groups = unique([starts(low); tops(low)]', 'rows', 'stable');
for g = 1:size(groups, 1)
    lo = groups(g, 1);
    top = groups(g, 2);
    z = reshape(ranges(low & starts == lo & tops == top, 1), 1, []);
    names = joined(z, gbd.ui.byLang(lang, 've', 'and'));
    if lo == top
        c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Arama aralığı %s için %d dişten başlar. Bu sayı alttan kesilmenin ' ...
            'sınırındadır. Arama buna izin verir.'], ['The search range of %s starts at %d teeth. This count is just at the ' ...
            'limit of undercut. The search allows it.']), names, lo); %#ok<AGROW>
    else
        c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Arama aralığı %s için %d dişten başlar. %d–%d dişli olanlar alttan ' ...
            'kesiktir. Arama bunlara yine de izin verir.'], ['The search range of %s starts at %d teeth. Gears of %d–%d ' ...
            'teeth are undercut. The search allows them all the same.']), names, lo, lo, top); %#ok<AGROW>
    end
end
% the teeth of the design
if ~isempty(design)
    teeth = joined(arrayfun(@(r) sprintf('%s = %d', design{r, 1}, design{r, 2}), 1:size(design, 1), ...
        'UniformOutput', false), gbd.ui.byLang(lang, 've', 'and'));
    tops = zeros(1, size(design, 1));
    for r = 1:size(design, 1)
        [~, tops(r)] = limit(alpha, design{r, 3});
    end
    under = design(reshape([design{:, 2}], 1, []) <= tops, 1);
    if isempty(under)
        s = gbd.ui.byLang(lang, 'Alttan kesik dişli yoktur.', 'No gear is undercut.');
        if all(tops == tops(1))
            s = sprintf(gbd.ui.byLang(lang, 'Hiçbiri alttan kesik değildir, çünkü hepsinin en az %d dişi vardır.', ...
                'None is undercut, because each has at least %d teeth.'), tops(1) + 1);
        end
    else
        s = sprintf(gbd.ui.byLang(lang, 'Şunlar alttan kesiktir: %s.', 'These are undercut: %s.'), ...
            joined(reshape(under, 1, []), gbd.ui.byLang(lang, 've', 'and')));
    end
    c{end + 1} = [sprintf(gbd.ui.byLang(lang, 'Bu tasarımın diş sayıları %s. ', 'The tooth counts of this design are %s. '), ...
        teeth) s];
end
end

function [zmin, top] = limit(alpha, beta)
% The smallest tooth count free of undercut and the largest undercut count of a gear of
% helix angle beta [deg] at the normal pressure angle alpha [deg].
at = atand(tand(alpha) / cosd(beta));
zmin = 2 * cosd(beta) / sind(at)^2;
top = floor(zmin);
if abs(zmin - round(zmin)) < 1e-9
    top = round(zmin) - 1;
end
end

function s = joined(c, word)
% 'a', 'a and b', 'a, b and c'.
if numel(c) < 2
    s = strjoin(c, '');
else
    s = [strjoin(c(1:end - 1), ', ') ' ' word ' ' c{end}];
end
end

function s = source(lang)
% The place of the undercut limit.
s = gbd.ui.byLang(lang, 'Dudley''s Handbook of Practical Gear Design and Manufacture, bölüm 9.1.2', ...
    'Dudley''s Handbook of Practical Gear Design and Manufacture, section 9.1.2');
end
