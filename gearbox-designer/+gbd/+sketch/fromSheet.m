function [M, base] = fromSheet(sheet, added)
%FROMSHEET The drawing of a part of the design as a free drawing, to change at will.
%   M = gbd.sketch.fromSheet(sheet), sheet one of the sheets of gbd.cad.drawingPlan. The part is
%   in its real size, the origin on its axis at z = 0 in the main view, the other views where
%   the sheet has them; the paper of M (gbd.sketch.paper) has the size and the scale of the
%   sheet and lies where it lay. So every output looks as the sheet does.
%     outlines      lines, circles and arcs on KESIM, thin ones on INCE, centre lines and the
%                   lines of the cuts on YARDIMCI, cut faces as hatches on TARAMA
%     dimensions    dimensions that measure the outlines and follow them where they start at an
%                   end of one; radii and those with a bent line come as lines and texts
%     frames, datum and roughness signs, leaders      signs of the drawing
%     notes and names of the views                    texts
%     frame, title block and gear table               lines and texts on two locked layers,
%                   PAFTA and CERCEVE; the title block of the drawing itself is off
%   It is a copy: nothing goes back to the design.
%
%   [M, base] = gbd.sketch.fromSheet(sheet, added) opens the sheet to be edited: added is the drawing
%   the user has added to it so far (gbd.sketch.empty for none), which lies open on it, and
%   gbd.sketch.toOverrides(M, base) tells what the user has changed. What the design decides lies on
%   locked layers, the names of the others with 'P-' before them; open are the fits, the
%   tolerance frames and the roughness signs, on OLCU. Every entity of the sheet has props.key: the
%   keys of its proposals (gbd.cad.drw.proposals, joined with '|'), or '#' for one without. base has
%   those with a proposal as they are now.

R = gbd.cad.drw.rules();
mm = R.mm;
s = sheet.scale;
o = sheet.views(1).origin;                          % the main view gives the origin
real1 = @(q) (q - o) / s;                           % from the sheet to the drawing
edit = nargin > 1;
SHEET = {'KESIM', 'OLCU', 'YAZI', 'YARDIMCI', 'TARAMA', 'INCE'};
M = gbd.sketch.empty();
if edit
    M = relaid(added, sheet, -o / s);
    [M.layers.locked] = deal(false);                % the entities of the sheet come onto them
end
for name = {'TARAMA', 'INCE', 'PAFTA', 'CERCEVE'}
    M = gbd.sketch.layers(M, 'layer_add', struct('name', name{1}, 'color', 8 - (name{1}(1) == 'I')));
end
M.paper = setfield(gbd.sketch.paper(), 'at', -o / s); %#ok<SFLD>
[M.paper.size, M.paper.scale, M.paper.frame] = deal(sheet.size, s, false);
if edit
    for y = M.layers(ismember({M.layers.name}, SHEET))
        a = struct('name', ['P-' y.name], 'color', y.color, 'linetype', y.linetype, 'width', y.width);
        M = gbd.sketch.layers(M, 'layer_add', a);
    end
end
M.paper.title = sheet.title.name;
M.paper.number = sheet.title.partNo;

E = struct('type', {}, 'geom', {}, 'props', {}, 'layer', {});
for v = sheet.views
    at = @(q) real1(v.origin + v.scale * q);
    for q = v.outline
        layer = struct('visible', 'KESIM', 'thin', 'INCE', 'centre', 'YARDIMCI').(q.style);
        g = struct('p', at(q.p));
        if strcmp(q.type, 'line') && strcmp(layer, 'YARDIMCI')
            u = diff(q.p) / norm(diff(q.p));        % 3 mm on the paper beyond the part, as there
            g.p = g.p + [-1; 1] * 3 / s * u;
        elseif ~strcmp(q.type, 'line')
            g.r = q.r * v.scale / s;
            [g.a0, g.a1] = deal(q.a0, q.a1);
        end
        put(q.type, g, struct(), layer);
    end
    for q = reshape(v.hatch, 1, [])
        p = at(q{1});
        gap = max(1.2, min(3, largest(v.hatch) * v.scale / 6));
        put('hatch', struct('p', p, 'at', mean(p, 1), 'gap', gap), struct(), 'TARAMA');
    end
    for c = v.cuts
        L = c.line;                                 % in pieces where a text interrupts it
        for k = 1:2:size(L, 1)
            put('line', struct('p', real1(L(k:k + 1, :))), struct(), 'YARDIMCI');
        end
        put('line', struct('p', real1([L(1, :); L(1, :) + [0 6]])), struct(), 'KESIM');
        put('line', struct('p', real1([L(end, :); L(end, :) - [0 6]])), struct(), 'KESIM');
        for k = 1:2
            put('leader', struct('p', real1([c.arrows(k, 3:4); c.arrows(k, 1:2)])), struct(), 'OLCU');
            put('text', struct('p', real1(c.letters(k, :)), 'h', mm.text_title), struct('text', c.letter, 'anchor', 'cm'), 'YAZI');
        end
    end
end
[M, ~, made] = gbd.sketch.apply(M, 'add', struct('entities', E));
body = M;                                           % what the dimensions measure
body.entities = M.entities(ismember([M.entities.id], made));
E = E([]);
for d = sheet.dims
    dimension(d);
end
for m = sheet.marks
    mark(m);
end
bare = sheet;                                       % what is left: frame, tables, notes, names
bare.marks = sheet.marks([]);
for q = gbd.cad.drw.toPrims(bare, R).prims
    layer = 'PAFTA';
    if strcmp(q.type, 'text') && any(strcmp(q.layer, {'note', 'view'}))
        layer = 'YAZI';
    elseif strcmp(q.layer, 'note')
        layer = 'INCE';
    elseif q.lw >= mm.line_thick
        layer = 'CERCEVE';
    end
    element(q, layer);
end
M = gbd.sketch.apply(M, 'add', struct('entities', E));
for name = {'PAFTA', 'CERCEVE'}
    M = gbd.sketch.layers(M, 'layer_set', struct('name', name{1}, 'locked', true));
end
base = [];
if edit
    for name = strcat('P-', SHEET)
        M = gbd.sketch.layers(M, 'layer_set', struct('name', name{1}, 'locked', true));
    end
    base = gbd.sketch.empty();
    base.paper = M.paper;
    base.entities = M.entities(arrayfun(@(e) isfield(e.props, 'key') && ~strcmp(e.props.key, '#'), M.entities));
    base.next = M.next;
end

    function put(type, g, q, layer)
        if edit && ~isfield(q, 'key')
            q.key = '#';
            if any(strcmp(layer, SHEET))
                layer = ['P-' layer];
            end
        end
        E(end + 1) = struct('type', type, 'geom', g, 'props', q, 'layer', layer);
    end

    function element(q, layer)
        % An element of the sheet as the line, circle, arc or text it is.
        g = struct('p', real1(q.p));
        p = struct();
        switch q.type
            case 'text'
                g.h = q.h;
                p = struct('text', q.text, 'anchor', q.anchor);
            case {'circle', 'arc'}
                [g.r, g.a0, g.a1] = deal(q.r / s, q.a0, q.a1);
        end
        put(q.type, g, p, layer);
    end

    function dimension(d)
        v = sheet.views(strcmp({sheet.views.name}, d.view));
        turned = strcmp(d.dir, 'v');
        k = {};
        if edit && ~isempty(d.ruleId)
            k = {'key', strjoin(strcat(sheet.partId, '/', d.surfaceId, '/fit'), '|')};
        end
        across = 2 - turned;                        % it may start at either end of a cylinder:
        [~, i] = min(abs(v.origin(across) + v.scale * d.a(:, across) - d.line(1, across)));  % the near one
        p = real1(v.origin + v.scale * [d.a(i, :); d.b(min(i, end), :)]);
        if ~strcmp(d.kind, 'radius') && size(d.line, 1) == 2 && d.turned == turned && abs(diff(d.line(:, across))) < 1e-6
            at = d.textAt;
            at(across) = d.line(1, across);
            g = struct('p', p, 'at', real1(at), 'dir', 90 * turned, 'h', mm.text_dim, 'ref', zeros(2));
            for j = 1:2
                e = gbd.sketch.geom.snap(body, p(j, :), {'endpoint'}, 1e-6);
                if ~isempty(e)
                    g.ref(j, :) = e.ref;
                end
            end
            q = struct('kind', 'linear', 'before', d.before, 'after', d.after, k{:});
            [e, msg] = gbd.sketch.entity('dim', g, q);
            if isempty(msg)
                if ~strcmp(gbd.sketch.dimText(e, sheet.lang), d.text)
                    q.text = extractBetween([d.text, char(0)], strlength(d.before) + 1, strlength(d.text) - strlength(d.after));
                    q.text = char(q.text);
                end
                put('dim', g, q, 'OLCU');
                return
            end
        end
        [L, t] = gbd.cad.drw.dimPrims(d, mm);
        for q = L
            element(q, 'OLCU');
        end
        put('text', struct('p', real1(t.at), 'h', t.h, 'dir', 90 * t.turned), struct('text', t.text, 'anchor', 'cm', k{:}), 'OLCU');
    end

    function k = keyOf(m, key)
        % The key of a proposal with those of the equal surfaces it is drawn for.
        k = {};
        if edit
            [~, name] = fileparts(key);
            k = {'key', strjoin(unique([{key}, reshape(m.also(endsWith(m.also, ['/' name])), 1, [])], 'stable'), '|')};
        end
    end

    function mark(m)
        % A datum, or frames above each other with a roughness sign and one leader; what has no
        % sign of its own here (a text on a line, a long stem) comes as lines and texts.
        h = mm.text_dim;
        rest = m.prims;
        if strcmp(m.kind, 'datum') && abs(m.stem - 0.8 * h) < 1e-6
            put('datum', struct('p', real1(m.at), 'dir', m.way, 'h', h), struct('letter', m.letter), 'OLCU');
            rest = rest([]);
        elseif ~isempty(m.frames) || ~isempty(m.Ra)
            for j = 1:numel(m.frames)
                f = m.frames(j);
                key = keyOf(m, f.key);
                put('gdt', struct('p', real1(m.items(j, :)), 'h', h), struct('characteristic', f.characteristic, ...
                    'value', f.value_mm, 'zone', f.zone, 'modifier', f.modifier, 'datums', {f.datumRefs}, key{:}), 'OLCU');
            end
            if ~isempty(m.Ra)
                key = keyOf(m, m.Ra.key);
                put('surface', struct('p', real1(m.items(end, :)), 'h', h), struct('Ra', m.Ra.Ra, key{:}), 'OLCU');
            end
            rest = rest(strcmp({rest.layer}, 'leader'));
        end
        for q = rest
            element(q, 'OLCU');
        end
        for q = m.ext.'
            put('line', struct('p', real1(reshape(q, 2, 2).')), struct(), 'OLCU');
        end
        if ~isempty(m.leader)
            put('leader', struct('p', real1(flipud(m.leader)), 'h', h), struct(), 'OLCU');
        end
    end
end

function M = relaid(M, sheet, at)
% A drawing on the paper of the sheet, each line at its place on the paper. at is the lower left
% corner of that paper in the drawing.
from = gbd.sketch.out.layout(M).origin;
k = M.paper.scale / sheet.scale;
A = gbd.sketch.geom.similarity('scale', [0 0], k);
A.t = at - from * k;
for i = 1:numel(M.entities)
    M.entities(i) = gbd.sketch.geom.mapped(M.entities(i), A);
end
end

function w = largest(hatch)
% The longest side of the boxes around the cut faces.
w = max(cellfun(@(q) max(max(q, [], 1) - min(q, [], 1)), hatch));
end
