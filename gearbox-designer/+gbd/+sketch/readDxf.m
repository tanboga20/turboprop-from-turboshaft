function [M, R] = readDxf(file)
%READDXF A drawing from a DXF file of this app or of another CAD program.
%   [M, R] = gbd.sketch.readDxf(file) reads the ASCII form of any release and never raises an
%   error for a file that is none. M is the drawing (gbd.sketch.empty when nothing was read), R
%   says how it went:
%     state     'read', 'binary' (a binary DXF), 'bad' (no whole DXF file) or 'empty'
%     left      what could not be drawn here, struct array type and count
%     unit      'inch', 'foot', 'cm', 'dm', 'm', 'mil' or 'um' when the file counts in it and the
%               sizes were changed to mm, else ''
%     smooth    the number of ellipses and splines, which became short straight pieces
%
%   LINE, CIRCLE, ARC, POINT, LWPOLYLINE and POLYLINE (with their arcs), ELLIPSE, SPLINE,
%   SOLID and TRACE (their outline), TEXT, MTEXT (a text for each line) and ATTRIB come as
%   what they are; HATCH as a hatch when lines and arcs bound it; INSERT as a placed block
%   when it is scaled alike in both directions; DIMENSION as the block the other program drew
%   for it, so it shows its value but measures nothing. Objects seen from below (extrusion
%   0 0 -1) are mirrored back. Entities of the paper space and 3-D ones are left out and
%   counted. A layer that is off or frozen is hidden, and so is DEFPOINTS, which no program
%   prints; a locked one stays locked.
%
%   The heights in a drawing are those on the paper (gbd.sketch.paper), those in the file
%   lengths of the drawing. The file is therefore given a paper first: at the scale its line
%   patterns are made for ($LTSCALE, as gbd.sketch.out.dxf writes it) when that is one of
%   gbd.sketch.paperScales, else at the largest scale up to 1:1 at which it fits on A4 or A3.
%   Texts look as large beside the part as in the other program then.
%   Source: AutoCAD DXF reference, group codes of the entities, as known to the author; the
%   tests read files that ezdxf wrote.

M = gbd.sketch.empty();
R = struct('state', 'bad', 'left', struct('type', {}, 'count', {}), 'unit', '', 'smooth', 0);
fid = fopen(file, 'r');
if fid < 0
    return
end
bytes = fread(fid, [1 Inf], '*uint8');
fclose(fid);
if numel(bytes) > 18 && strcmp(char(bytes(1:18)), 'AutoCAD Binary DXF')
    R.state = 'binary';
    return
end
[c, s, v] = groups(bytes);
if isempty(c) || ~any(c == 0 & strcmp(s, 'EOF')) || ~any(c == 2 & strcmp(s, 'ENTITIES'))
    return
end
start = [find(c == 0), numel(c) + 1];
kind = s(start(1:end - 1));
section = '';
B = struct('name', {}, 'base', {}, 'rows', {});
[inEntities, inLayers] = deal(zeros(1, 0));
for k = 1:numel(kind)
    switch kind{k}
        case 'SECTION'
            section = word(k, 2);
        case 'ENDSEC'
            section = '';
        case 'BLOCK'
            B(end + 1) = struct('name', word(k, 2), 'base', [first(k, 10, 0), first(k, 20, 0)], 'rows', []); %#ok<AGROW>
        case 'ENDBLK'
        case 'LAYER'
            inLayers(end + 1) = k; %#ok<AGROW>
        otherwise
            if strcmp(section, 'ENTITIES')
                inEntities(end + 1) = k; %#ok<AGROW>
            elseif strcmp(section, 'BLOCKS') && ~isempty(B)
                B(end).rows(end + 1) = k;
            end
    end
end

UNITS = {1, 25.4, 'inch'; 2, 304.8, 'foot'; 5, 10, 'cm'; 6, 1000, 'm'; 9, 0.0254, 'mil'; 13, 1e-3, 'um'; 14, 100, 'dm'};
mm = 1;
u = find([UNITS{:, 1}] == header('$INSUNITS', 4), 1);
if ~isempty(u)
    [mm, R.unit] = UNITS{u, 2:3};
end
M.layers = layersOf();
M.current = M.layers(1).name;
[done, blockName] = deal(false(1, numel(B)), repmat({''}, 1, numel(B)));
E = converted(inEntities);
shown = [E, M.blocks.entities];
used = {shown.layer};
idle = ismember({M.layers.name}, {'0', 'DEFPOINTS'}) & ~ismember({M.layers.name}, used);
if ~all(idle)
    M.layers(idle) = [];
    M.current = M.layers(1).name;
end
if isempty(E)
    [M, R.state] = deal(gbd.sketch.empty(), 'empty');
    return
end
M = gbd.sketch.geom.put(M, E);
M = onPaper(M, header('$LTSCALE', 1));
R.state = 'read';

    % ---- the groups of the file
    function x = first(k, code, default)
        i = start(k) + find(c(start(k) + 1:start(k + 1) - 1) == code, 1);
        x = default;
        if ~isempty(i) && ~isnan(v(i))
            x = v(i);
        end
    end

    function x = every(k, code)
        i = start(k) + 1:start(k + 1) - 1;
        x = reshape(v(i(c(i) == code)), [], 1);
    end

    function t = word(k, code)
        i = start(k) + 1:start(k + 1) - 1;
        i = i(c(i) == code);
        t = '';
        if ~isempty(i)
            t = s{i(1)};
        end
    end

    function x = header(name, default)
        i = find(c == 9 & strcmp(s, name), 1);
        x = default;
        if ~isempty(i) && i < numel(c) && ~isnan(v(i + 1))
            x = v(i + 1);
        end
    end

    function miss(type)
        i = find(strcmp({R.left.type}, type), 1);
        if isempty(i)
            R.left(end + 1) = struct('type', type, 'count', 1);
        else
            R.left(i).count = R.left(i).count + 1;
        end
    end

    % ---- layers
    function L = layersOf()
        L = M.layers([]);
        names = arrayfun(@(k) word(k, 2), inLayers, 'UniformOutput', false);
        for k = [inLayers; 1:numel(inLayers)]
            color = first(k(1), 62, 7);
            state = first(k(1), 70, 0);
            [L, i] = withLayer(L, names{k(2)}, color, lineType(word(k(1), 6)), first(k(1), 370, -1) / 100);
            L(i).visible = color > 0 && ~bitand(state, 1) && ~strcmp(L(i).name, 'DEFPOINTS');
            L(i).locked = bitand(state, 4) > 0;
        end
        rows = [inEntities, B.rows];
        for name = unique(arrayfun(@(k) word(k, 8), rows, 'UniformOutput', false))
            L = withLayer(L, name{1}, 7, 'continuous', -1);
        end
        if isempty(L)
            L = withLayer(L, '0', 7, 'continuous', -1);
        end
    end

    function [L, i] = withLayer(L, title, color, type, width)
        % The layers with one of this name, and which it is.
        name = nameOf(title);
        i = find(strcmp({L.name}, name), 1);
        if ~isempty(i)
            return
        end
        i = numel(L) + 1;
        if strcmp(title, name)
            title = '';
        end
        if ~(width >= 0.05)
            width = gbd.sketch.lineWidth(name, type);
        end
        L(i) = struct('name', name, 'title', title, 'color', min(max(abs(color), 1), 255), ...
            'linetype', type, 'width', width, 'visible', true, 'locked', false);
    end

    % ---- entities
    function E = converted(rows)
        % The entities of these rows of the file, those of a block or of the drawing.
        parts = cell(1, numel(rows));
        n = 1;
        while n <= numel(rows)
            id = rows(n);
            type = kind{id};
            last = n;
            if strcmp(type, 'POLYLINE')             % its corners follow as entities of their own
                last = n + find(strcmp(kind(rows(n + 1:end)), 'SEQEND'), 1);
                if isempty(last)
                    last = numel(rows);
                end
            end
            if ~any(strcmp(type, {'VERTEX', 'SEQEND', 'VIEWPORT', 'ATTDEF'}))
                if first(id, 67, 0) == 1
                    miss([type ' (paper space)']);
                else
                    try
                        parts{n} = one(id, type, rows(n + 1:last));
                    catch err
                        if ~any(strcmp(err.identifier, {'gbd:sketch:dxf', 'gbd:sketch:type'}))
                            rethrow(err);
                        end
                        parts{n} = [];
                    end
                    if isempty(parts{n})
                        miss(type);
                    end
                end
            end
            n = last + 1;
        end
        E = [M.entities([]), parts{:}];
    end

    function E = one(k, type, corners)
        p = [first(k, 10, NaN), first(k, 20, NaN)];
        normal = [first(k, 210, 0), first(k, 220, 0), first(k, 230, 1)];
        if norm(normal(1:2)) > 1e-6 * abs(normal(3))
            skip();                                 % it lies in a slanted plane
        end
        below = normal(3) < 0;
        layer = nameOf(word(k, 8));
        [g, q, name] = deal(struct(), struct(), '');
        switch type
            case 'LINE'
                [name, g.p, below] = deal('line', [p; first(k, 11, NaN), first(k, 21, NaN)], false);
            case 'POINT'
                [name, g.p, below] = deal('point', p, false);
            case 'CIRCLE'
                [name, g.p, g.r] = deal('circle', p, first(k, 40, NaN));
            case 'ARC'
                [name, g.p, g.r, g.a0, g.a1] = deal('arc', p, first(k, 40, NaN), first(k, 50, NaN), first(k, 51, NaN));
            case 'LWPOLYLINE'
                i = start(k) + 1:start(k + 1) - 1;
                at = find(c(i) == 10);
                g.p = [every(k, 10), every(k, 20)];
                g.b = zeros(numel(at), 1);
                bent = find(c(i) == 42);
                for j = bent
                    g.b(find(at < j, 1, 'last')) = v(i(j));
                end
                [name, g.closed] = deal('polyline', bitand(first(k, 70, 0), 1) > 0);
            case 'POLYLINE'
                flags = first(k, 70, 0);
                corners = corners(strcmp(kind(corners), 'VERTEX'));
                corners = corners(arrayfun(@(j) ~bitand(first(j, 70, 0), 16), corners));
                if bitand(flags, 16 + 64)           % a mesh
                    skip();
                end
                g.p = [arrayfun(@(j) first(j, 10, NaN), corners(:)), arrayfun(@(j) first(j, 20, NaN), corners(:))];
                g.b = arrayfun(@(j) first(j, 42, 0), corners(:));
                [name, g.closed] = deal('polyline', bitand(flags, 1) > 0);
            case {'SOLID', 'TRACE'}
                g.p = [p; first(k, 11, NaN), first(k, 21, NaN); first(k, 13, first(k, 12, NaN)), ...
                    first(k, 23, first(k, 22, NaN)); first(k, 12, NaN), first(k, 22, NaN)];
                [name, g.closed] = deal('polyline', true);
            case 'ELLIPSE'
                a = [first(k, 11, NaN), first(k, 21, NaN)];
                b = first(k, 40, NaN) * [-a(2), a(1)] * (1 - 2 * below);
                t = [first(k, 41, 0), first(k, 42, 2 * pi)];
                t(2) = t(2) + 2 * pi * (t(2) <= t(1));
                whole = t(2) - t(1) > 2 * pi - 1e-6;
                t = linspace(t(1), t(2), 1 + max(8, ceil(diff(t) / (2 * pi) * 128))).';
                g.p = p + cos(t(1:end - whole)) * a + sin(t(1:end - whole)) * b;
                [name, g.closed, below] = deal('polyline', whole, false);
                R.smooth = R.smooth + 1;
            case 'SPLINE'
                [g.p, g.closed] = spline1(k);
                [name, below] = deal('polyline', false);
                R.smooth = R.smooth + 1;
            case {'TEXT', 'ATTRIB', 'MTEXT'}
                E = texts(k, type, p, layer, below);
                return
            case 'HATCH'
                [name, g, q] = hatched(k);
            case {'INSERT', 'DIMENSION'}
                E = placed(k, type, p, layer, below);
                return
            otherwise
                skip();
        end
        E = made(name, g, q, layer, below);
    end

    function e = made(name, g, q, layer, below)
        [e, msg] = gbd.sketch.entity(name, g, q, layer);
        if ~isempty(msg)
            skip();
        end
        if below                                    % seen from the other side: x runs back
            e = gbd.sketch.geom.mapped(e, gbd.sketch.geom.similarity('mirror', [0 0], [0 1]));
        end
        if mm ~= 1
            e = gbd.sketch.geom.mapped(e, gbd.sketch.geom.similarity('scale', [0 0], mm));
            if strcmp(e.type, 'block')              % its contents are in mm already
                e.geom.scale = e.geom.scale / mm;
            elseif strcmp(e.type, 'hatch')
                e.geom.gap = e.geom.gap * mm;
            end
        end
        [e, msg] = gbd.sketch.geom.checked(e);      % within reach in mm too
        if ~isempty(msg)
            skip();
        end
    end

    function E = texts(k, type, p, layer, below)
        h = first(k, 40, NaN);
        angle = first(k, 50, 0);
        if strcmp(type, 'MTEXT')
            i = start(k) + 1:start(k + 1) - 1;
            rows = plainLines([s{i(c(i) == 3 | c(i) == 1)}]);
            if ~isnan(first(k, 11, NaN))
                angle = atan2d(first(k, 21, 0), first(k, 11, 1));
            end
            at = max(1, min(9, first(k, 71, 1)));
            [side, level] = deal(mod(at - 1, 3), floor((at - 1) / 3));      % 0 at the top
            step = 5 / 3 * h * first(k, 44, 1);
            p = p + (level / 2 * step * (numel(rows) - 1) - (1 - level / 2) * h) * up(angle);
            anchor = 'lcr';
            anchor = [anchor(side + 1), 'b'];
        else
            rows = plainLines(word(k, 1), true);
            step = 0;
            [across, high] = deal(first(k, 72, 0), first(k, 73 + strcmp(type, 'ATTRIB'), 0));
            anchor = 'lb';
            if across == 4
                anchor = 'cm';
            elseif across < 3 && high <= 3
                [a, b] = deal('lcr', 'bbmt');
                anchor = [a(across + 1), b(high + 1)];
            end
            if ~strcmp(anchor, 'lb')
                p = [first(k, 11, p(1)), first(k, 21, p(2))];
            end
        end
        E = M.entities([]);
        for n = 1:numel(rows)
            if ~isempty(strtrim(rows{n}))
                E(end + 1) = made('text', struct('p', p - step * (n - 1) * up(angle), 'h', h, 'dir', angle), ...
                    struct('text', rows{n}, 'anchor', anchor), layer, below); %#ok<AGROW>
            end
        end
    end

    function E = placed(k, type, p, layer, below)
        i = find(strcmpi({B.name}, word(k, 2)), 1);
        if isempty(i) || (strcmp(type, 'DIMENSION') && isempty(B(i).rows))
            skip();
        end
        if ~done(i)                                 % what it shows, before it is shown
            done(i) = true;
            inside = converted(B(i).rows);
            if ~isempty(inside)
                name = B(i).name;
                name = name(1:min(end, 50));
                n = 1;
                while any(strcmpi({M.blocks.name}, name))
                    n = n + 1;
                    name = sprintf('%s_%d', B(i).name(1:min(end, 50)), n);
                end
                N = gbd.sketch.geom.put(gbd.sketch.empty(), inside);
                blockName{i} = name;
                M.blocks(end + 1) = struct('name', name, 'base', B(i).base * mm, 'entities', N.entities);
            end
        end
        if isempty(blockName{i})                    % nothing in it, or it shows itself
            skip();
        end
        [f, turn] = deal([1 1], 0);
        if strcmp(type, 'DIMENSION')
            [p, below] = deal(B(i).base, false);         % its block lies where it is seen
        else
            f = [first(k, 41, 1), first(k, 42, 1)];
            turn = first(k, 50, 0);
        end
        if abs(abs(f(1)) - abs(f(2))) > 1e-6 * abs(f(1)) || ~all(f)
            skip();                                 % a circle would become an ellipse
        end
        E = M.entities([]);
        R0 = [cosd(turn), sind(turn); -sind(turn), cosd(turn)];
        for row = 0:max(1, first(k, 71, 1)) - 1
            for col = 0:max(1, first(k, 70, 1)) - 1
                shift = [0 0];
                if strcmp(type, 'INSERT')
                    shift = [col * first(k, 44, 0), row * first(k, 45, 0)] * R0;
                end
                E(end + 1) = made('block', struct('p', p + shift, 'angle', turn + 180 * (f(1) < 0), ...
                    'scale', abs(f(1)), 'flip', f(1) * f(2) < 0), struct('name', blockName{i}), layer, below); %#ok<AGROW>
                if strcmp(type, 'DIMENSION')
                    return
                end
            end
        end
    end

    function [q, closed] = spline1(k)
        % Points of a spline: of its control points, or through its fit points.
        P = [every(k, 10), every(k, 20)];
        w = every(k, 41);
        T = every(k, 40);
        n = first(k, 71, 3);
        closed = bitand(first(k, 70, 0), 1) > 0;
        K = size(P, 1);
        if K < 2 || numel(T) ~= K + n + 1
            fit = [every(k, 11), every(k, 21)];
            [~, g, msg] = gbd.sketch.shape('curve', fit);
            if ~isempty(msg)
                skip();
            end
            q = g.p;
            return
        end
        if numel(w) ~= K
            w = ones(K, 1);
        end
        knots = unique(T(n + 1:K + 1));
        t = unique([knots; reshape(knots(1:end - 1) + diff(knots) .* (1:15) / 16, [], 1)]);
        N = double(t >= T(1:end - 1).' & t < T(2:end).');
        N(t == T(end), find(T(1:end - 1) < T(end), 1, 'last')) = 1;
        for d = 1:n                                 % the basis functions, degree by degree
            for j = 1:size(N, 2) - 1
                [a, b] = deal(T(j + d) - T(j), T(j + d + 1) - T(j + 1));
                x = 0;
                if a > 0
                    x = (t - T(j)) / a .* N(:, j);
                end
                if b > 0
                    x = x + (T(j + d + 1) - t) / b .* N(:, j + 1);
                end
                N(:, j) = x;
            end
            N(:, end) = [];
        end
        q = N * (w .* P) ./ (N * w);
    end

    function [name, g, q] = hatched(k)
        % A hatch bounded by polylines, lines and arcs; its first pattern line is taken.
        i = start(k) + 1:start(k + 1) - 1;
        at = find(c(i) == 91, 1);
        if first(k, 70, 0) == 1 || isempty(at)      % filled with one colour
            skip();
        end
        loops = cell(1, v(i(at)));
        for n = 1:numel(loops)
            if bitand(take(92), 2)
                bent = take(72);
                take(73);
                Q = zeros(take(93), 3);
                for j = 1:size(Q, 1)
                    Q(j, 1:2) = [take(10), take(20)];
                    if bent
                        Q(j, 3) = take(42);
                    end
                end
            else
                Q = zeros(take(93), 3);
                for j = 1:size(Q, 1)
                    switch take(72)
                        case 1
                            Q(j, 1:2) = [take(10), take(20)];
                            [~] = [take(11), take(21)];
                        case 2
                            m = [take(10), take(20)];
                            r = take(40);
                            a = [take(50), take(51)];
                            side = 1;
                            if take(73) == 0        % its angles run clockwise
                                [a, side] = deal(-a, -1);
                            end
                            sweep = mod(a(2) - a(1) - side * 1e-9, side * 360) + side * 1e-9;
                            Q(j, :) = [m + r * [cosd(a(1)), sind(a(1))], tand(min(abs(sweep), 359.9) / 4) * sign(sweep)];
                            if size(Q, 1) == 1      % a whole circle in two halves
                                Q = [m + r * [1 0], 1; m - r * [1 0], 1];
                            end
                        otherwise
                            skip();
                    end
                end
            end
            loops{n} = Q;
        end
        area = cellfun(@(Q) abs(polyarea(Q(:, 1), Q(:, 2))), loops);
        [~, order] = sort(area, 'descend');
        Q = vertcat(loops{order});
        sizes = cellfun(@(Q) size(Q, 1), loops(order));
        step = [first(k, 45, 0), first(k, 46, 0)];
        g = struct('p', Q(:, 1:2), 'b', Q(:, 3), 'loop', repelem((1:numel(loops)).', sizes), ...
            'at', mean(loops{order(1)}(:, 1:2), 1), 'angle', mod(first(k, 53, 45), 180), 'gap', max(norm(step), 0.3 / mm));
        q = struct('pattern', 'lines');
        if first(k, 78, 1) == 2
            q.pattern = 'cross';
        end
        name = 'hatch';

        function x = take(code)
            % The next value of a group code, in the order of the file.
            next = at + find(c(i(at + 1:end)) == code, 1);
            if isempty(next)
                skip();
            end
            at = next;
            x = v(i(at));
        end
    end
end

function skip()
% The entity is none this page can draw.
error('gbd:sketch:dxf', 'Not drawn here.');
end

function [c, s, v] = groups(bytes)
% The group codes, the values as text and as numbers (NaN for a text).
text = native2unicode(bytes, 'UTF-8');
version = regexp(text(1:min(end, 4000)), '\$ACADVER\s+1\s+AC(\d+)', 'tokens', 'once');
if isempty(version) || str2double(version{1}) < 1021
    page = regexp(text(1:min(end, 8000)), '\$DWGCODEPAGE\s+3\s+(?:ANSI_|ansi_)(\d+)', 'tokens', 'once');
    code = 'windows-1254';                          % Turkish, where the file does not say
    if ~isempty(page) && any(strcmp(page{1}, {'1250', '1251', '1252', '1253', '1254', '1257'}))
        code = ['windows-' page{1}];
    end
    text = native2unicode(bytes, code);
end
lines = regexp(text, '\r\n|\n|\r', 'split');
if isempty(strtrim(lines{end}))
    lines(end) = [];
end
[c, s, v] = deal([], {}, []);
if numel(lines) < 4 || mod(numel(lines), 2)
    return
end
code = str2double(lines(1:2:end));
if any(isnan(code))
    return
end
c = code;
s = lines(2:2:end);
v = str2double(s);
named = c == 0 | c == 2 | c == 9;
s(named) = strtrim(s(named));
end

function n = up(angle)
% The way up from a text written at an angle.
n = [-sind(angle), cosd(angle)];
end

function name = nameOf(title)
name = gbd.sketch.layerName(title);
if isempty(name)
    name = '0';
end
end

function t = lineType(name)
% The line type of this app that is nearest to a name of another program.
name = upper(name);
t = 'continuous';
if ~isempty(regexp(name, 'PHANTOM|DIVIDE|ISO05|ISO12', 'once'))
    t = 'phantom';
elseif ~isempty(regexp(name, 'CENTER|DASHDOT|ISO04|ISO08|ISO10|CHAIN', 'once'))
    t = 'center';
elseif ~isempty(regexp(name, 'HIDDEN|DASH|DOT|ISO0[237]', 'once'))
    t = 'hidden';
end
end

function rows = plainLines(t, single)
% The lines of a text without the signs that format it.
if nargin < 2
    t = regexprep(t, '\\[fFHWQTACpLlOoKk][^;\\{}]*;|\\[LlOoKk]', '');
    t = regexprep(t, '\\S([^;^/#]*)[\^/#]\s*([^;]*);', '$1/$2');
    t = regexprep(t, '\\P|\n', char(10)); %#ok<CHARTEN>
    t = strrep(t, '\~', ' ');
    t = regexprep(t, '(?<!\\)[{}]', '');
    t = regexprep(t, '\\([\\{}])', '$1');
end
for pair = {'%%[cC]', 'Ø'; '%%[dD]', '°'; '%%[pP]', '±'; '%%[uUoO]', ''; '\^ ', '^'}.'
    t = regexprep(t, pair{1}, pair{2});
end
[hex, rest] = regexp(t, '\\U\+([0-9A-Fa-f]{4})', 'tokens', 'split');
t = strjoin(rest, cellfun(@(h) char(hex2dec(h{1})), hex, 'UniformOutput', false));
rows = regexp(t, '\n', 'split');
end

function M = onPaper(M, ltscale)
% The paper of the file, and its heights and gaps as they come out on it.
box = gbd.sketch.geom.extent(gbd.sketch.geom.flat(M));
scales = gbd.sketch.paperScales();
near = find(abs(scales * ltscale - 1) < 1e-6, 1);
if ltscale > 0 && ltscale ~= 1 && ~isempty(near)
    M.paper.scale = scales(near);
else
    scales = scales(scales <= 1);
    M.paper.scale = scales(end);
    found = false;
    for k = 1:2 * numel(scales)                     % A4 and A3 at each of them
        N = M;
        N.paper.scale = scales(ceil(k / 2));
        N.paper.size = sprintf('A%d', 4 - mod(k + 1, 2));
        if ~found && gbd.sketch.out.layout(N, box).fits
            M.paper = N.paper;
            found = true;
        end
    end
end
M.entities = lowered(M.entities, M.paper.scale);
for k = 1:numel(M.blocks)
    M.blocks(k).entities = lowered(M.blocks(k).entities, M.paper.scale);
end
end

function E = lowered(E, s)
for k = 1:numel(E)
    for f = {'h', 'gap'}
        if isfield(E(k).geom, f{1})
            E(k).geom.(f{1}) = E(k).geom.(f{1}) * s;
        end
    end
end
end
