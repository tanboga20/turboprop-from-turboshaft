function html = stepSketch(e, lang)
%STEPSKETCH The sketch of a calculation step for its page, '' for a step without one.
%   html = gbd.report.stepSketch(e, lang): e a trace entry (gbd.trace.Recorder), lang 'tr' or
%   'en'. A figure of an HTML page: an SVG picture to scale, drawn from the rows of the entry,
%   and a caption that names in words what the letters of the picture mean, so that the reader
%   knows them before the first formula. gbd.report.entryHtml puts it above the formula; its
%   style sheet holds the rules of the classes.
%   One step has a sketch: layout.offset, the triangle of the shaft centres of M3. The view
%   runs along the shafts: O the axis of the input pinion, P that of the output gear, Q that of
%   an idler shaft and Q′ the second one, its mirror image about OP (gbd.arch.m3.offset). The
%   circles are the tip circles of the gears.

lang = checkLang(lang);
html = '';
if ~strcmp(e.id, 'layout.offset')
    return
end
names = [reshape(e.inputs.name, [], 1); reshape(e.outputs.name, [], 1)];
values = [reshape(e.inputs.value, [], 1); reshape(e.outputs.value, [], 1)];
need = {'a_1', 'a_2', 'e', 'y', 'α', 'β', 'd_a1', 'd_a2', 'd_a3', 'd_a4'};
[found, at] = ismember(need, names);
if ~all(found) || ~all(cellfun(@(v) isnumeric(v) && isscalar(v) && isfinite(v), values(at)))
    return
end
v = [values{at}];
[a1, offset, y, alpha, beta] = deal(v(1), v(3), v(4), v(5), v(6));
r = v(7:10) / 2;                            % the tip radii: gears 1 to 4
q = a1 * cosd(alpha);                       % the place of the idlers along OP

left = min([-r(1), q - r(2), offset - r(4)]);
right = max([r(1), q + r(2), offset + r(4)]);
half = max([r(1), y + max(r(2), r(3)), r(4)]);
[W, edge] = deal(620, 10);
s = min((W - 2 * edge) / (right - left), 170 / half);
X = @(x) W / 2 + s * (x - (left + right) / 2);
Y = @(h) edge + s * (half - h);
circle = @(class, x, h, radius) sprintf('<circle class="%s" cx="%.1f" cy="%.1f" r="%.1f"/>\n', class, X(x), Y(h), s * radius);
side = @(class, x1, h1, x2, h2) sprintf('<line class="%s" x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f"/>\n', ...
    class, X(x1), Y(h1), X(x2), Y(h2));
word = @(class, x, h, dx, dy, text) sprintf('<text class="%s" x="%.1f" y="%.1f">%s</text>\n', class, X(x) + dx, Y(h) + dy, text);
sub = @(letter, k) sprintf('%s<tspan dy="4" font-size="10">%d</tspan>', letter, k);

gears = [circle('sk2', offset, 0, r(4)), circle('sk1', q, y, r(2)), circle('sk1', q, -y, r(2)), ...
    circle('sk2', q, y, r(3)), circle('sk2', q, -y, r(3)), circle('sk1', 0, 0, r(1))];
% the triangle O, Q, P and, dashed, its mirror image
lines = [side('skb', 0, 0, q, -y), side('skb', q, -y, offset, 0), side('ska', 0, 0, q, y), side('ska', q, y, offset, 0), ...
    side('ska', 0, 0, offset, 0), arc(X(0), Y(0), 36, 0, alpha), arc(X(offset), Y(0), 36, 180 - beta, 180)];
points = '';
for p = [0, offset, q, q; 0, 0, y, -y]
    points = [points, sprintf('<circle class="skp" cx="%.1f" cy="%.1f" r="3.5"/>\n', X(p(1)), Y(p(2)))]; %#ok<AGROW>
end
letters = [word('skl', 0, 0, -13, 5, 'O'), word('skl', offset, 0, 13, 5, 'P'), word('skl', q, y, 0, -9, 'Q'), ...
    word('skl', q, -y, 0, 19, 'Q&#8242;'), ...
    word('skt', q / 2, y / 2, -14, -4, sub('a', 1)), word('skt', (q + offset) / 2, y / 2, 14, -4, sub('a', 2)), ...
    word('skt', offset / 2, 0, 0, 17, sprintf('e = %s mm', gbd.ui.fmt(offset, lang, 'Significant', 4))), ...
    word('skt', 0, 0, 49 * cosd(alpha / 2), 5 - 49 * sind(alpha / 2), '&#945;'), ...
    word('skt', offset, 0, -49 * cosd(beta / 2), 5 - 49 * sind(beta / 2), '&#946;')];
html = sprintf(['<figure class="sketch"><svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %.0f" role="img" ' ...
    'aria-label="%s">\n%s</svg>\n<figcaption>%s</figcaption></figure>\n'], W, 2 * edge + 2 * s * half, ...
    gbd.ui.esc(gbd.ui.str('m3_sketch_alt', lang)), ...
    [gears, lines, points, letters], gbd.ui.esc(gbd.ui.str('m3_sketch_caption', lang)));
end

function s = arc(x, y, r, from, to)
% The arc of an angle at a corner of the triangle, in degrees from the direction of OP.
s = sprintf('<path class="skb" d="M%.1f %.1fA%d %d 0 0 0 %.1f %.1f"/>\n', x + r * cosd(from), y - r * sind(from), r, r, ...
    x + r * cosd(to), y - r * sind(to));
end
