function p = prims(M, e, lang, free)
%PRIMS An entity as the lines, arcs, circles and texts it is drawn with.
%   p = gbd.sketch.prims(M, e, lang) is a row of elements of gbd.cad.drw.prim for the entity
%   e of the drawing M, texts in lang ('tr' or 'en'): a polyline as its pieces, a placed
%   block as its contents, a dimension with its lines, arrows and text, a tolerance frame,
%   datum or surface sign as on the sheets (gbd.cad.drw.frame, datumSymbol, surfaceSymbol).
%   The layer of an element is that of a sheet; its colour comes from e.layer.
%   The heights of e are those on the paper, so they are divided by the scale of the paper
%   of M here (gbd.sketch.paper), and so is the distance of the lines of a hatch.
%   p = gbd.sketch.prims(M, e, lang, free) leaves the boxes free, rows [x0 y0 x1 y1]
%   (gbd.sketch.geom.textBoxes), out of a hatch, so that a text on it can be read.
%
%   Arrows 0.8 of the text height long and a third as wide, extension lines that start
%   0.3 and end 0.5 of it away, texts 0.4 of it beside their line, a point as a cross of
%   1 mm: assumptions of the app, for the look only. The text of a dimension runs along its
%   line, readable from below or from the right; the angle of a text [deg] stands in its
%   field a0, which gbd.cad.drw.prim leaves empty for texts ([] is 0).

prim = @gbd.cad.drw.prim;
k = 1 / M.paper.scale;
for f = {'h', 'gap'}
    if isfield(e.geom, f{1})
        e.geom.(f{1}) = k * e.geom.(f{1});
    end
end
g = e.geom;
switch e.type
    case {'line', 'polyline', 'circle', 'arc'}
        p = prim();
        for P = gbd.sketch.geom.pieces(e.type, g).'
            if P(7) == 0
                p = [p, prim('line', [P(1:2).'; P(3:4).'])]; %#ok<AGROW>
            elseif abs(P(9)) >= 360
                p = [p, prim('circle', P(5:6).', P(7))]; %#ok<AGROW>
            else
                a = sort([P(8), P(8) + P(9)]);
                p = [p, prim('arc', P(5:6).', P(7), a(1), a(2))]; %#ok<AGROW>
            end
        end
    case 'point'
        p = [prim('line', g.p + k * [-0.5 0; 0.5 0]), prim('line', g.p + k * [0 -0.5; 0 0.5])];
    case 'text'
        p = prim('text', g.p, e.props.text, g.h, e.props.anchor);
        p.a0 = g.dir;
    case 'leader'
        p = leader(g.p, e.props.tip, g.h);
        if ~isempty(e.props.text)
            way = sign(g.p(end, 1) - g.p(end - 1, 1));
            way = way + (way == 0);
            anchor = 'lm';
            if way < 0
                anchor = 'rm';
            end
            p = [p, prim('text', g.p(end, :) + [0.4 * way * g.h, 0], e.props.text, g.h, anchor, ...
                'layer', 'leader')];
        end
    case 'dim'
        p = dimension(e, gbd.sketch.dimText(e, lang));
    case 'gdt'
        q = e.props;
        C = gbd.calc.gdt.frame(q.characteristic, q.value, q.zone, q.modifier, q.datums, q.isSize);
        p = gbd.cad.drw.frame(C.cells{1 + strcmp(lang, 'en')}, g.p(1), g.p(2), g.h);
        if ~isempty(g.leader)
            p = [p, leader(g.leader, 'arrow', g.h)];
        end
    case 'datum'
        p = gbd.cad.drw.datumSymbol(e.props.letter, g.p(1), g.p(2), g.h, g.dir);
    case 'surface'
        p = gbd.cad.drw.surfaceSymbol(e.props.Ra, g.p(1), g.p(2), g.h, lang);
    case 'hatch'
        p = gbd.sketch.geom.hatchLines(e);
        if nargin > 3
            p = gbd.sketch.geom.cutOut(p, free);
        end
    case 'block'
        parts = cell(1, 0);
        for f = gbd.sketch.geom.contents(M, e)
            parts{end + 1} = gbd.sketch.prims(M, f, lang, zeros(0, 4)); %#ok<AGROW>
        end
        p = [prim(), parts{:}];
end
end

function p = dimension(e, s)
% The lines, arrows and text of a dimension that shows the text s.
prim = @gbd.cad.drw.prim;
g = e.geom;
h = g.h;
c = g.p(1, :);
switch e.props.kind
    case {'linear', 'aligned'}
        u = [cosd(g.dir), sind(g.dir)];
        if strcmp(e.props.kind, 'aligned')
            u = (g.p(2, :) - c) / norm(g.p(2, :) - c);
        end
        n = [-u(2), u(1)];
        off = (g.at - g.p) * n.';                   % from each point to the dimension line
        q = g.p + off * n;
        if (q(2, :) - q(1, :)) * u.' < 0
            u = -u;
        end
        p = [prim(), arrows(q, [-u; u], norm(q(2, :) - q(1, :)), h)];
        for k = 1:2
            if abs(off(k)) > 0.3 * h
                away = sign(off(k)) * n;
                p = [p, prim('line', [g.p(k, :) + 0.3 * h * away; q(k, :) + 0.5 * h * away])]; %#ok<AGROW>
            end
        end
        along = min(max((g.at - q(1, :)) * u.', 0), norm(q(2, :) - q(1, :)));
        tip = q(1, :) + ((g.at - q(1, :)) * u.') * u;
        if norm(tip - (q(1, :) + along * u)) > 1e-9     % the text stands outside: a line to it
            p = [p, prim('line', [q(1, :) + along * u; tip])];
        end
        p = [p, beside(g.at, u, s, h)];
    case 'angle'
        [a, w] = gbd.sketch.geom.sector(e);
        r = norm(g.at - c);
        rim = c + r * [cosd([a; a + w]), sind([a; a + w])];
        t = [sind(a), -cosd(a); -sind(a + w), cosd(a + w)];
        p = [prim('arc', c, r, a, a + w), arrowhead(rim(1, :), t(1, :), h), arrowhead(rim(2, :), t(2, :), h)];
        for k = 1:2                                 % from the leg out to the arc
            leg = g.p(1 + k, :);
            [~, j] = min(vecnorm(rim - (c + r * (leg - c) / norm(leg - c)), 2, 2));
            d = rim(j, :) - leg;
            if norm(leg - c) < r - 0.3 * h
                p = [p, prim('line', [leg + 0.3 * h * d / norm(d); rim(j, :) + 0.5 * h * d / norm(d)])]; %#ok<AGROW>
            end
        end
        w = (g.at - c) / r;
        p = [p, beside(g.at, [-w(2), w(1)], s, h)];
    otherwise
        r = norm(g.p(2, :) - c);
        w = g.p(2, :) - c;
        if norm(g.at - c) > 1e-9
            w = g.at - c;
        end
        w = w / norm(w);
        rim = c + r * w;
        far = norm(g.at - c) > r;
        if strcmp(e.props.kind, 'diameter')
            ends = [c - r * w; rim];
            p = [prim('line', [ends(1, :); ends(2, :)]), arrowhead(ends(1, :), -w, h), arrowhead(rim, w, h)];
            if far
                p = [p, prim('line', [rim; g.at])];
            end
        else
            p = arrowhead(rim, w * (1 - 2 * far), h);
            if (g.p(2, :) - c) * w.' < -1e-9        % the arc lies on the other side of its centre
                rim = c - r * w;
                p = arrowhead(rim, -w, h);
            end
            if norm(g.at - rim) > 1e-9
                p = [p, prim('line', [rim; g.at])];
            end
        end
        p = [p, beside(g.at, w, s, h)];
end
end

function p = arrows(q, out, long, h)
% The dimension line between the points q with an arrow at each, from outside when the line
% has no room for them.
prim = @gbd.cad.drw.prim;
p = prim('line', q);
if long >= 2.5 * 0.8 * h
    p = [p, arrowhead(q(1, :), out(1, :), h), arrowhead(q(2, :), out(2, :), h)];
else
    for k = 1:2
        p = [p, arrowhead(q(k, :), -out(k, :), h), prim('line', [q(k, :); q(k, :) + 1.6 * h * out(k, :)])]; %#ok<AGROW>
    end
end
end

function p = arrowhead(tip, way, h)
% An arrow that points along way, its tip at the point tip.
n = [-way(2), way(1)];
back = tip - 0.8 * h * way;
p = gbd.cad.drw.prim('line', [tip; back + 0.8 / 6 * h * n; back - 0.8 / 6 * h * n; tip]);
end

function p = beside(at, u, s, h)
% The text s along a line of the direction u, its middle above the point at of the line.
a = gbd.sketch.geom.readable(atan2d(u(2), u(1)));
p = gbd.cad.drw.prim('text', at + 0.9 * h * [-sind(a), cosd(a)], s, h, 'cm');
p.a0 = a;
end

function p = leader(q, tip, h)
% A line of several pieces with a sign at its first point.
p = gbd.cad.drw.prim('line', q, 'layer', 'leader');
way = (q(1, :) - q(2, :)) / norm(q(1, :) - q(2, :));
switch tip
    case 'arrow'
        p = [p, arrowhead(q(1, :), way, h)];
    case 'dot'
        p = [p, gbd.cad.drw.prim('circle', q(1, :), 0.2 * h, 'layer', 'leader')];
end
end
