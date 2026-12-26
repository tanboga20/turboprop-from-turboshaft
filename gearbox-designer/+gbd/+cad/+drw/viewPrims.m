function p = viewPrims(v, mm)
%VIEWPRIMS A view of a sheet as elements, as the preview draws it.
%   p = gbd.cad.drw.viewPrims(v, mm): v an element of sheet.views, mm the sizes of the drawing
%   rules (R.mm). p are elements of gbd.cad.drw.prim on the layer 'view', in mm on the sheet:
%   the visible edges, the centre lines in dashes and dots, the cut faces hatched at 45°, and
%   the lines of the sections cut in this view with their arrows and letters, the circles round
%   what a detail enlarges. The hatch lines
%   stand 3 mm apart (or as v.hatchStyle says), on a small part closer (assumption of the app: at least six lines on
%   the largest cut face).

s = v.scale;
o = v.origin;
prim = @gbd.cad.drw.prim;
thin = {'layer', 'view', 'lw', mm.line_thin};
parts = {};
gap = 3;
if ~isempty(v.hatch)
    size1 = max(cellfun(@(q) max(max(q, [], 1) - min(q, [], 1)), v.hatch)) * s;
    gap = max(1.2, min(gap, size1 / 6));
end
for k = 1:numel(v.hatch)
    if isempty(v.hatchStyle)
        parts{end + 1} = hatched(o + s * v.hatch{k}, gap, 45, thin); %#ok<AGROW>
    else
        parts{end + 1} = hatched(o + s * v.hatch{k}, v.hatchStyle(k, 2), v.hatchStyle(k, 1), thin); %#ok<AGROW>
    end
end
for e = v.outline
    e.p = o + s * e.p;
    e.r = s * e.r;
    e.layer = 'view';
    if strcmp(e.style, 'visible')
        e.lw = mm.line_thick;
        parts{end + 1} = rmfield(e, 'style'); %#ok<AGROW>
    elseif strcmp(e.style, 'thin')
        e.lw = mm.line_thin;
        parts{end + 1} = rmfield(e, 'style'); %#ok<AGROW>
    elseif strcmp(e.type, 'line')
        e.p = e.p + [-1; 1] * 3 * (e.p(2, :) - e.p(1, :)) / norm(e.p(2, :) - e.p(1, :));
        parts{end + 1} = chain(@(t) e.p(1, :) + t * (e.p(2, :) - e.p(1, :)), norm(e.p(2, :) - e.p(1, :)), thin); %#ok<AGROW>
    else
        n = max(8, round(2 * pi * e.r / 14));
        a = 360 / n;
        for i = 0:n - 1
            parts{end + 1} = [prim('arc', e.p, e.r, i * a, (i + 0.72) * a, thin{:}), ...
                prim('arc', e.p, e.r, (i + 0.83) * a, (i + 0.89) * a, thin{:})]; %#ok<AGROW>
        end
    end
end
for c = v.cuts
    L = c.line;                            % in pieces where a text interrupts it
    for k = 1:2:size(L, 1)
        parts{end + 1} = chain(@(t) L(k, :) + t * (L(k + 1, :) - L(k, :)), L(k + 1, 2) - L(k, 2), thin); %#ok<AGROW>
    end
    parts{end + 1} = [prim('line', [L(1, :); L(1, :) + [0 6]], 'layer', 'view', 'lw', mm.line_thick), ...
        prim('line', [L(end, :); L(end, :) - [0 6]], 'layer', 'view', 'lw', mm.line_thick)]; %#ok<AGROW>
    for k = 1:2
        a = c.arrows(k, :);
        parts{end + 1} = [prim('line', [a(1:2); a(3:4)], 'layer', 'view', 'lw', mm.line_thin), ...
            arrowHead(a(3:4), a(1:2) - a(3:4), mm.arrow_length * 1.4, 'view'), ...
            prim('text', c.letters(k, :), c.letter, mm.text_title, 'cm', thin{:})]; %#ok<AGROW>
    end
end
p = [prim(), parts{:}, v.zooms];
end

function p = chain(at, len, opts)
% Dashes and dots along a line, at(t) its point at the share t of its length [mm].
n = max(1, round(len / 14));
p = gbd.cad.drw.prim();
if len < 8
    p = gbd.cad.drw.prim('line', [at(0); at(1)], opts{:});
    return
end
for i = 0:n - 1
    p = [p, gbd.cad.drw.prim('line', [at(i / n); at((i + 0.72) / n)], opts{:}), ...
        gbd.cad.drw.prim('line', [at((i + 0.83) / n); at((i + 0.89) / n)], opts{:})]; %#ok<AGROW>
end
end

function p = hatched(q, gap, angle, opts)
% Lines at 45° or 135° inside a polygon; their places do not depend on it, so that neighbouring
% faces of one part have one hatch.
turn = [1 - 2 * (angle > 90), 1];          % the one is the mirror image of the other
q = q .* turn;
g = gap * sqrt(2);
c = q(:, 2) - q(:, 1);                     % the line y = x + c through each corner
next = circshift(q, -1);
d = next(:, 2) - next(:, 1);
p = gbd.cad.drw.prim();
for k = ceil(min(c) / g):floor(max(c) / g)
    at = k * g + 1e-7;
    over = (c - at) .* (d - at) < 0;
    t = (at - c(over)) ./ (d(over) - c(over));
    x = sort(q(over, 1) + t .* (next(over, 1) - q(over, 1)));
    for i = 1:2:numel(x) - 1
        if x(i + 1) - x(i) > 0.05
            p = [p, gbd.cad.drw.prim('line', [x(i), x(i) + at; x(i + 1), x(i + 1) + at] .* turn, opts{:})]; %#ok<AGROW>
        end
    end
end
end
