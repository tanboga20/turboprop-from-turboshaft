function svg = blankSvg(part, B, lang)
%BLANKSVG The blank of a part with the finished part drawn in it, cut along the axis.
%   svg = gbd.report.blankSvg(part, B, lang): part a gbd.cad.newPart, B its gbd.prod.blank,
%   lang 'tr' or 'en'. An SVG picture for an HTML page: the metal of the blank grey, the
%   finished part blue, both at one scale about the horizontal axis, with the largest diameter
%   and the length of the blank [mm]. A casting has the shape of the part and is drawn alone.
%   '' for a part without features (one entered by its sizes), for a bought one and for one cut
%   from ready tube or plate. The colours
%   are in the picture itself, so it looks the same on every page.

lang = checkLang(lang);
svg = '';
if isempty(part.features) || any(strcmp(B.shape, {'', 'pipe', 'plate'}))
    return
end
off = warning('off', 'MATLAB:polyshape:repairedBySimplify');
restore = onCleanup(@() warning(off));
phi = directions(part, ~any(strcmp(part.kind, {'carrier', 'housing'})));
H = {halfSection(part, phi(1)), halfSection(part, phi(2))};
S = B.steps;
if ~isempty(B.section)
    S = [min(B.section(:, 1)), max(B.section(:, 1)), B.D];
end
[zb, rb] = deal(zeros(1, 0));
for k = 1:2
    [a, b] = boundingbox(H{k});
    [zb, rb] = deal([zb, a], [rb, b(2)]); %#ok<AGROW>
end
if isempty(S)
    S = [min(zb), max(zb), 0];
end
z = [min([S(1, 1), zb]), max([S(end, 2), zb])];
R = max([rb; repmat(max(S(:, 3)) / 2, 1, 2)]);
[W, left, top] = deal(700, 70, 14);
s = min([4, 240 / sum(R), (W - left - 20) / diff(z)]);
x0 = left + (W - left - 20 - s * diff(z)) / 2;
cy = top + s * R(1);
X = @(q) x0 + s * (q - z(1));

out = '';
if ~isempty(B.section)
    [q, r] = deal(B.section(:, 1), B.section(:, 2));
    for u = [-1 1]
        out = [out, polygon(X(q), cy + u * s * r, 'blank')]; %#ok<AGROW>
    end
elseif ~isempty(B.steps)
    q = reshape(S(:, [1 2]).', [], 1);
    r = reshape(S(:, [3 3]).', [], 1) / 2;
    if B.d > 0                              % a tube: its two walls
        for u = [-1 1]
            out = [out, polygon(X([q; flipud(q)]), cy + u * s * [r; repmat(B.d / 2, numel(q), 1)], 'blank')]; %#ok<AGROW>
        end
    else
        out = polygon(X([q; flipud(q)]), cy + s * [-r; flipud(r)], 'blank');
    end
end
for k = 1:2
    [x, y] = boundary(H{k});
    out = [out, polygon(X(x), cy + (2 * k - 3) * s * y, 'part')]; %#ok<AGROW>
end
out = [out, line(X(z(1)) - 14, cy, X(z(2)) + 14, cy, 'axis')];
base = cy + s * R(2) + 24;
if ~strcmp(B.shape, 'casting')
    number = @(v) gbd.ui.fmt(round(v, 1), lang, 'Significant', 6);
    out = [out, line(X(z(1)), base - 12, X(z(1)), base + 4, 'ext'), line(X(z(2)), base - 12, X(z(2)), base + 4, 'ext'), ...
        line(X(z(1)), base, X(z(2)), base, 'ext'), ...
        sprintf('<text class="size" x="%.1f" y="%.1f">%s mm</text>\n', mean(X(z)), base + 15, number(B.L))];
    x = X(z(1)) - 26;
    out = [out, line(x, cy - s * B.D / 2, x, cy + s * B.D / 2, 'ext'), line(x - 4, cy - s * B.D / 2, x + 18, cy - s * B.D / 2, 'ext'), ...
        line(x - 4, cy + s * B.D / 2, x + 18, cy + s * B.D / 2, 'ext'), ...
        sprintf('<text class="size" transform="translate(%.1f %.1f) rotate(-90)">Ø%s mm</text>\n', x - 6, cy, number(B.D))];
    base = base + 18;
end
style = ['.blank{fill:#d5dae1;stroke:#8a94a3;stroke-width:1;stroke-dasharray:5 3}' ...
    '.part{fill:#7ea6d8;stroke:#1b3b63;stroke-width:1.2;fill-rule:evenodd}' ...
    '.axis{stroke:#b42318;stroke-width:.8;stroke-dasharray:12 3 2 3}.ext{stroke:#5b6675;stroke-width:.8}' ...
    '.size{font:12px "Segoe UI",Arial,sans-serif;fill:#1d2733;text-anchor:middle}'];
svg = sprintf(['<svg class="blankview" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %.0f" role="img" ' ...
    'aria-label="%s"><style>%s</style>\n%s</svg>\n'], W, base + 8, esc(part.(['name_' lang])), style, out);
end

function s = polygon(x, y, class)
% Closed loops, separated by NaN.
s = '';
x = [reshape(x, [], 1); NaN];
y = [reshape(y, [], 1); NaN];
from = 1;
for k = find(isnan(x)).'
    if k > from
        s = [s, 'M', strtrim(sprintf('%.2f %.2f ', [x(from:k - 1), y(from:k - 1)].')), 'Z']; %#ok<AGROW>
    end
    from = k + 1;
end
s = sprintf('<path class="%s" d="%s"/>\n', class, s);
end

function s = line(x1, y1, x2, y2, class)
s = sprintf('<line class="%s" x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f"/>\n', class, x1, y1, x2, y2);
end
