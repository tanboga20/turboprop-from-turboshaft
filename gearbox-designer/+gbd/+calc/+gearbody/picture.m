function svg = picture(g, R, lang)
%PICTURE What the judged resonance of a gear body looks like, as an SVG picture for an HTML page.
%   svg = gbd.calc.gearbody.picture(g, R, lang): g one gear of R = gbd.calc.gearbody.compute with a row
%   worst, lang 'tr' or 'en'. '' for a gear without one.
%
%   Left the gear from the front with its wave: the parts marked + bend towards the reader while those
%   marked - bend away. Right frequency against speed: blue the natural frequencies of waves of this
%   kind, orange the frequency at which the teeth push, grey the speeds the gearbox runs at for long.
%   The circle marks where the pushing meets the gear. The colours are in the picture itself, so it
%   looks the same on every page.

svg = '';
if isempty(g.worst)
    return
end
T = @(key, varargin) escaped(pick(gbd.calc.shared.say(['audit_gear_' key], varargin{:}), lang));
[x, m] = deal(g.worst, g.M(g.worst.mode));
e = g.E(x.mesh);
c = struct('blue', '#216699', 'orange', '#d97300', 'red', '#b42318', 'ink', '#45525f', 'band', '#8c99ab');
[W, H] = deal(720, 300);
out = [wheel(g, m, c, 120, 142), sprintf('<text x="120" y="276" text-anchor="middle">%s</text>', waves(m, T))];

% the speeds: the range with room beside it, and where the lines meet if that is near
lo = min([0.75, R.range(1) - 0.1, max(x.at - 0.06, 0.5)]);
hi = max([1.15, R.range(2) + 0.08, min(x.at + 0.06, 1.6)]);
force = @(s) x.order * e.n / 60 * s;
way = sign(x.way + 0.5) * (x.way ~= 0);
s = linspace(lo, hi, 21);
same = g.M([g.M.D] == m.D);
[bottom, top] = deal(0.55 * x.f_force, 1.35 * max(x.f_force, x.f_mode));
[x0, x1, y0, y1] = deal(330, 700, 250, 20);
X = @(s) x0 + (x1 - x0) * (s - lo) / (hi - lo);
Y = @(f) y0 - (y0 - y1) * (f - bottom) / (top - bottom);
out = [out, sprintf('<rect x="%.1f" y="%g" width="%.1f" height="%g" fill="%s" fill-opacity="0.18"/>', X(R.range(1)), y1, ...
    max(2, X(R.range(2)) - X(R.range(1))), y0 - y1, c.band)];
for f = nice(bottom, top)
    out = [out, sprintf(['<line x1="%g" x2="%g" y1="%.1f" y2="%.1f" stroke="%s" stroke-opacity="0.18"/>' ...
        '<text x="%g" y="%.1f" text-anchor="end">%s</text>'], x0, x1, Y(f), Y(f), c.ink, x0 - 6, Y(f) + 4, ...
        gbd.ui.fmtShort(f / 1000, lang))]; %#ok<AGROW>
end
for p = nice(100 * lo, 100 * hi)
    out = [out, sprintf('<line x1="%.1f" x2="%.1f" y1="%g" y2="%g" stroke="%s"/><text x="%.1f" y="%g" text-anchor="middle">%g</text>', ...
        X(p / 100), X(p / 100), y0, y0 + 4, c.ink, X(p / 100), y0 + 17, p)]; %#ok<AGROW>
end
for q = same
    f = arrayfun(@(v) gbd.calc.gearbody.waveAt(q, e.spin / 60 * v, way), s);
    out = [out, line(X(s), Y(f), f > bottom & f < top, c.blue, 1.4 + 1.4 * (q.f == m.f))]; %#ok<AGROW>
end
f = force(s);
out = [out, line(X(s), Y(f), f > bottom & f < top, c.orange, 2.8)];
at = min(max(x.at, lo), hi);
if x.at >= lo && x.at <= hi
    mark = c.ink;
    if ~strcmp(g.state, 'pass')
        mark = c.red;
    end
    out = [out, sprintf('<circle cx="%.1f" cy="%.1f" r="7" fill="none" stroke="%s" stroke-width="2.6"/>', X(at), Y(force(at)), mark)];
end
out = [out, sprintf('<path d="M%g %gV%gH%g" fill="none" stroke="%s"/>', x0, y1, y0, x1, c.ink), ...
    sprintf('<text x="%g" y="%g" text-anchor="middle">%s</text>', (x0 + x1) / 2, y0 + 36, T('axis_speed')), ...
    sprintf('<text transform="translate(%g %g) rotate(-90)" text-anchor="middle">%s</text>', x0 - 46, (y0 + y1) / 2, T('axis_frequency'))];
key = {c.blue, 'line_mode'; c.orange, 'line_teeth'; c.band, 'line_range'};
for i = 1:size(key, 1)
    at = [x0 - 60, x0 + 100, x0 + 260];
    out = [out, sprintf('<rect x="%g" y="%g" width="16" height="5" fill="%s"/><text x="%g" y="%g">%s</text>', ...
        at(i), H + 5, key{i, 1}, at(i) + 21, H + 12, T(key{i, 2}))]; %#ok<AGROW>
end
svg = sprintf(['<svg viewBox="0 0 %d %d" width="100%%" style="max-width:%dpx;background:#fff" role="img" aria-label="%s" ' ...
    'font-family="Segoe UI, Arial, sans-serif" font-size="12.5" fill="%s">%s</svg>'], W, H + 22, W, T('picture'), c.ink, out);
end

function s = wheel(g, m, c, cx, cy)
% The gear from the front, a sector per half wave.
r = [min(g.body.seg(:, 1)), max(g.body.seg(:, 2))];
q = 104 / r(2);
D = m.D;
[s, signs] = deal('');
at = mean(r);                                        % where + and - stand: in the middle of the material
if ~isempty(g.body.web)
    at = mean(g.body.web(1:2));
elseif q * diff(r) < 17
    at = r(1) - 13 / q;                              % a thin ring has no room for them
end
if D == 0
    s = sprintf('<circle cx="%g" cy="%g" r="%.1f" fill="#e7eef5" stroke="%s"/>', cx, cy, q * r(2), c.ink);
    signs = [signs, sprintf('<text x="%g" y="%.1f" text-anchor="middle" font-size="18" fill="%s">+</text>', cx, cy - q * at + 6, c.blue)];
else
    for i = 1:2 * D
        a = pi / D * [i - 1.5, i - 0.5] - pi / 2;
        p = q * [r(2) * cos(a); r(2) * sin(a)] + [cx; cy];
        fill = {'#cfe0ef', '#f7dcc0'};
        s = [s, sprintf('<path d="M%.1f %.1fL%.1f %.1fA%.1f %.1f 0 0 1 %.1f %.1fZ" fill="%s" stroke="%s" stroke-width="0.6"/>', ...
            cx, cy, p(1, 1), p(2, 1), q * r(2), q * r(2), p(1, 2), p(2, 2), fill{1 + mod(i, 2)}, c.ink)]; %#ok<AGROW>
        if D <= 8
            b = mean(a);
            signs = [signs, sprintf('<text x="%.1f" y="%.1f" text-anchor="middle" font-size="17">%s</text>', ...
                cx + q * at * cos(b), cy + q * at * sin(b) + 6, char(43 + 8679 * mod(i + 1, 2)))]; %#ok<AGROW>
        end
    end
end
rings = r(1);
if ~isempty(g.body.web)
    rings = [r(1), g.body.web(1:2)];
end
for i = numel(rings):-1:1
    hole = {'none', '#ffffff'};
    s = [s, sprintf('<circle cx="%g" cy="%g" r="%.1f" fill="%s" stroke="%s"/>', cx, cy, q * rings(i), hole{1 + (i == 1)}, c.ink)]; %#ok<AGROW>
end
s = [s, signs];
end

function s = line(x, y, on, colour, width)
s = '';
if sum(on) > 1
    s = sprintf('%.1f,%.1f ', [x(on); y(on)]);
    s = sprintf('<polyline points="%s" fill="none" stroke="%s" stroke-width="%g"/>', strtrim(s), colour, width);
end
end

function v = nice(a, b)
% Four to seven round numbers between a and b.
d = 10^floor(log10((b - a) / 4));
d = d * max([1 2 5] .* ([1 2 5] * d <= (b - a) / 4 * 1.0001));
v = ceil(a / d) * d:d:b;
end

function t = waves(m, T)
if m.D < 2
    t = T(sprintf('shape_%d', m.D));
else
    t = T('shape', {sprintf('%d', m.D), sprintf('%d', m.D)});
end
end

function t = pick(both, lang)
t = both{1 + strcmp(lang, 'en')};
end

function s = escaped(s)
s = strrep(strrep(strrep(s, '&', '&amp;'), '<', '&lt;'), '"', '&quot;');
end
