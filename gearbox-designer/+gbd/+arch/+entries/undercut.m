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
%   (cell(0, 3)). c is a cell row of texts in lang ('tr' or 'en'): the limit of each
%   helix angle the ranges hold, with its numbers; for the ranges that start at or below
%   their largest undercut count, which counts are undercut (ranges of the same start
%   and the same largest undercut count in one sentence, their names joined "a, b and c")
%   and that the search still accepts them; and whether the design's teeth are
%   undercut. teeth.rules states the limit and the ranges (gbd.arch.m0.run,
%   gbd.arch.m1.run, gbd.arch.m3.run, gbd.arch.m4.run), a stage entry the design.

f = @(x) gbd.ui.fmt(x, lang);
tr = strcmp(lang, 'tr');
c = cell(1, 0);
betas = unique(cell2mat(ranges(:, 3)), 'stable');
for b = reshape(betas, 1, [])
    [zmin, top] = limit(alpha, b);
    if b == 0
        c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Profil kaydırması olmayan (x = 0) düz bir dişlinin alttan ' ...
            'kesilme sınırı α_n = %s°''de z_min = 2/sin²(α_n) = %s (%s): en çok %d dişi olan bir dişli alttan ' ...
            'kesilir (%d dişte sınırda), en az %d dişi olan kesilmez.'], ['A spur gear without profile ' ...
            'shift (x = 0) is free of undercut at α_n = %s° from z_min = 2/sin²(α_n) = %s teeth on (%s): a ' ...
            'gear of %d teeth or fewer is undercut (%d marginally), one of %d or more is not.']), f(alpha), ...
            gbd.ui.fmt(zmin, lang, 'Significant', 3), source(lang), top, top, top + 1); %#ok<AGROW>
    else
        c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Helisel bir dişli (β = %s°) alın kesitindeki eşdeğer düz ' ...
            'dişliyle değerlendirilir: tan(α_t) = tan(α_n)/cos(β), z_min = 2·cos(β)/sin²(α_t) = %s (%s); en ' ...
            'çok %d dişi olan alttan kesilir (%d dişte sınırda), en az %d dişi olan kesilmez.'], ['A helical ' ...
            'gear (β = %s°) is judged by the spur gear of its transverse section: tan(α_t) = tan(α_n)/cos(β), ' ...
            'z_min = 2·cos(β)/sin²(α_t) = %s (%s); a gear of %d teeth or fewer is undercut (%d marginally), ' ...
            'one of %d or more is not.']), f(b), gbd.ui.fmt(zmin, lang, 'Significant', 3), source(lang), ...
            top, top, top + 1); %#ok<AGROW>
    end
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
    many = numel(z) > 1;
    names = joined(z, gbd.ui.byLang(lang, 've', 'and'));
    if lo == top && tr
        s = sprintf('%s %s alt ucu %d: %d diş alttan kesilmenin sınırındadır; arama onu kabul eder.', ...
            names, pick(many, 'aralığının', 'aralıklarının'), lo, lo);
    elseif lo == top
        s = sprintf('The range%s of %s start%s at %d, which is marginal; the search accepts it.', ...
            pick(many, '', 's'), names, pick(many, 's', ''), lo);
    elseif tr
        s = sprintf('%s %s alt ucu %d: %d–%d dişi olanlar alttan kesiktir; arama onları yine de kabul eder.', ...
            names, pick(many, 'aralığının', 'aralıklarının'), lo, lo, top);
    else
        s = sprintf(['The range%s of %s start%s at %d: those of %d–%d teeth are undercut; the search still ' ...
            'accepts them.'], pick(many, '', 's'), names, pick(many, 's', ''), lo, lo, top);
    end
    c{end + 1} = s; %#ok<AGROW>
end
% the teeth of the design
if ~isempty(design)
    teeth = strjoin(arrayfun(@(r) sprintf('%s = %d', design{r, 1}, design{r, 2}), 1:size(design, 1), ...
        'UniformOutput', false), ', ');
    tops = zeros(1, size(design, 1));
    for r = 1:size(design, 1)
        [~, tops(r)] = limit(alpha, design{r, 3});
    end
    under = design(reshape([design{:, 2}], 1, []) <= tops, 1);
    n = size(design, 1);
    if isempty(under) && all(tops == tops(1))
        who = gbd.ui.byLang(lang, {'bu dişli', 'ikisi de', 'hepsi'}, {'it has', 'both have', 'all have'});
        c{end + 1} = sprintf(gbd.ui.byLang(lang, 'Bu tasarımda %s: %s en az %d dişlidir, alttan kesilmez.', ...
            'This design has %s: %s at least %d teeth, free of undercut.'), teeth, who{min(n, 3)}, tops(1) + 1);
    elseif isempty(under)
        c{end + 1} = sprintf(gbd.ui.byLang(lang, 'Bu tasarımda %s: hiçbiri alttan kesilmez.', ...
            'This design has %s: none is undercut.'), teeth);
    elseif isscalar(under)
        c{end + 1} = sprintf(gbd.ui.byLang(lang, 'Bu tasarımda %s; alttan kesik olan: %s.', ...
            'This design has %s; undercut: %s.'), teeth, under{1});
    else
        c{end + 1} = sprintf(gbd.ui.byLang(lang, 'Bu tasarımda %s; alttan kesik olanlar: %s.', ...
            'This design has %s; undercut: %s.'), teeth, joined(reshape(under, 1, []), gbd.ui.byLang(lang, ...
            've', 'and')));
    end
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

function s = pick(many, one, more)
% one for a single range, more for several.
if many
    s = more;
else
    s = one;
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
