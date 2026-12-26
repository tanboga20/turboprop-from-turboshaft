function write(file, D)
%WRITE A drawing as an ASCII DXF file of AutoCAD Release 12 (AC1009).
%   gbd.cad.dxf.write(file, D) writes the drawing D whole or not at all
%   (gbd.io.writeAtomic). Lengths in the unit of the drawing (mm in this app), angles in
%   degrees, anticlockwise from +X.
%
%   D.layers    struct array: name (capital letters, digits, '$', '_' and '-', up to 31
%               characters), color (AutoCAD colour index 1 to 255), ltype ('CONTINUOUS',
%               'CENTER' or 'DASHED'). The layer 0 of every drawing is added
%   D.entities  struct array with the fields
%     type      'LINE' (xy 2x2), 'CIRCLE' (xy the centre, r), 'ARC' (xy the centre, r,
%               anticlockwise from a0 to a1), 'POLYLINE' (xy Kx2; closed when its last row
%               repeats the first; b, when it is there and not empty, Kx1 the bulge of the
%               piece from each point: the tangent of a quarter of its angle, 0 for a
%               straight one, above 0 when it turns left) or 'TEXT' (xy the left end of its
%               base line, text, h its height; a0 its angle when it is turned)
%     layer     the name of its layer; the entity takes colour and line type from it
%     xy, r, a0, a1, text, h   as the type asks, the others []
%   D.ltscale   (optional) the scale of the dash patterns, 1 when it is missing
%
%   Sections HEADER, TABLES (LTYPE, LAYER, STYLE) and ENTITIES. Release 12 takes a file
%   without BLOCKS. Numbers have ten significant digits and no exponent. A character
%   outside ASCII is written \U+XXXX, as AutoCAD does; the text style names the TrueType
%   font Arial, which has the Turkish and the Greek letters.
%   Dash patterns (assumption of the app, for the look only): centre line 18 3 3 3, dashed
%   line 6 3.
%   Source: AutoCAD Release 12 DXF reference (martinreddy.net/gfx/3d/DXF12.spec): group
%   codes, order of the tables, strings under 256 characters.
%   Error gbd:cad:dxf for a drawing that does not follow the above; no file is written.

LTYPES = struct('name', {'CONTINUOUS', 'CENTER', 'DASHED'}, ...
    'text', {'Solid line', 'Center line', 'Dashed line'}, 'pattern', {[], [18 -3 3 -3], [6 -3]});
FONT = 'arial.ttf';

layers = [struct('name', '0', 'color', 7, 'ltype', 'CONTINUOUS'), reshape(D.layers, 1, [])];
[~, first] = unique({layers.name}, 'stable');
layers = layers(first);
for one = layers
    if isempty(regexp(one.name, '^[A-Z0-9$_-]{1,31}$', 'once')) ...
            || ~any(strcmp(one.ltype, {LTYPES.name})) || ~any(one.color == 1:255)
        fail('The layer "%s" has a name, a colour or a line type that the file does not take.', one.name);
    end
end
scale = 1;
if isfield(D, 'ltscale')
    scale = D.ltscale;
end

body = cell(1, numel(D.entities));
box = zeros(0, 2);
for k = 1:numel(D.entities)
    e = checked(D.entities(k), k, {layers.name});
    body{k} = entity(e);
    box = [box; reach(e)]; %#ok<AGROW>
end

head = [pair(9, '$ACADVER'), pair(1, 'AC1009'), pair(9, '$LTSCALE'), pair(40, num(scale))];
if ~isempty(box)
    head = [head, pair(9, '$EXTMIN'), point(10, min(box, [], 1)), ...
        pair(9, '$EXTMAX'), point(10, max(box, [], 1))];
end

ltypes = cell(1, numel(LTYPES));
for k = 1:numel(LTYPES)
    p = LTYPES(k).pattern;
    ltypes{k} = [pair(0, 'LTYPE'), pair(2, LTYPES(k).name), pair(70, '0'), pair(3, LTYPES(k).text), ...
        pair(72, '65'), pair(73, sprintf('%d', numel(p))), pair(40, num(sum(abs(p))))];
    for dash = p
        ltypes{k} = [ltypes{k}, pair(49, num(dash))];
    end
end
rows = cell(1, numel(layers));
for k = 1:numel(layers)
    rows{k} = [pair(0, 'LAYER'), pair(2, layers(k).name), pair(70, '0'), ...
        pair(62, sprintf('%d', layers(k).color)), pair(6, layers(k).ltype)];
end
style = [pair(0, 'STYLE'), pair(2, 'STANDARD'), pair(70, '0'), pair(40, '0'), pair(41, '1'), ...
    pair(50, '0'), pair(71, '0'), pair(42, '1'), pair(3, FONT), pair(4, '')];

gbd.io.writeAtomic(file, [section('HEADER', head), ...
    section('TABLES', [table('LTYPE', ltypes), table('LAYER', rows), table('STYLE', {style})]), ...
    section('ENTITIES', [body{:}]), pair(0, 'EOF')]);
end

function e = checked(e, k, layers)
% The entity k with every field, after its values are checked.
for f = {'xy', 'r', 'a0', 'a1', 'text', 'h', 'b'}
    if ~isfield(e, f{1})
        e.(f{1}) = [];
    end
end
switch e.type
    case 'LINE'
        ok = isequal(size(e.xy), [2 2]);
    case 'CIRCLE'
        ok = isequal(size(e.xy), [1 2]) && isPositive(e.r);
    case 'ARC'
        ok = isequal(size(e.xy), [1 2]) && isPositive(e.r) && isFinite(e.a0) && isFinite(e.a1);
    case 'POLYLINE'
        ok = size(e.xy, 1) > 1 && size(e.xy, 2) == 2 ...
            && (isempty(e.b) || (isequal(size(e.b), [size(e.xy, 1), 1]) && all(isfinite(e.b))));
    case 'TEXT'
        ok = isequal(size(e.xy), [1 2]) && isPositive(e.h);
        text = char(e.text);
        if isempty(strtrim(text)) || any(text < 32) || numel(escaped(text)) > 255
            fail('Entity %d: a text needs 1 to 255 characters on one line, \\U+XXXX counted as seven.', k);
        end
    otherwise
        fail('Entity %d: the type %s is not one the file takes.', k, char(e.type));
end
if ~ok || ~isreal(e.xy) || ~all(isfinite(e.xy(:)))
    fail('Entity %d (%s): a point, a radius, an angle or a height is missing or is no number.', k, e.type);
end
if ~any(strcmp(e.layer, layers))
    fail('Entity %d (%s): its layer %s is not in the list of layers.', k, e.type, char(e.layer));
end
end

function s = entity(e)
% The groups of one entity.
s = [pair(0, e.type), pair(8, e.layer)];
switch e.type
    case 'LINE'
        s = [s, point(10, e.xy(1, :)), point(11, e.xy(2, :))];
    case 'CIRCLE'
        s = [s, point(10, e.xy), pair(40, num(e.r))];
    case 'ARC'
        s = [s, point(10, e.xy), pair(40, num(e.r)), pair(50, num(e.a0)), pair(51, num(e.a1))];
    case 'TEXT'
        s = [s, point(10, e.xy), pair(40, num(e.h)), pair(1, escaped(char(e.text)))];
        if ~isempty(e.a0) && e.a0 ~= 0
            s = [s, pair(50, num(e.a0))];
        end
    case 'POLYLINE'
        xy = e.xy;
        b = [e.b; zeros(size(xy, 1) * isempty(e.b), 1)];
        closed = size(xy, 1) > 3 - any(b) && isequal(xy(1, :), xy(end, :));
        if closed
            xy(end, :) = [];
            b(end) = [];
        end
        c = [num(xy(:, 1)), num(xy(:, 2))].';
        vertex = [pair(0, 'VERTEX'), pair(8, e.layer), pair(10, '%s'), pair(20, '%s'), pair(30, '0')];
        if any(b)
            c = [c; num(b).'];
            vertex = [vertex, pair(42, '%s')];
        end
        s = [s, pair(66, '1'), point(10, [0 0]), pair(70, sprintf('%d', closed)), ...
            sprintf(vertex, c{:}), pair(0, 'SEQEND'), pair(8, e.layer)];
end
end

function box = reach(e)
% Two corners that hold the entity (an arc's full circle, the arcs of a polyline by the
% largest height above their chords; a text's left end).
box = [min(e.xy, [], 1); max(e.xy, [], 1)];
if any(strcmp(e.type, {'CIRCLE', 'ARC'}))
    box = box + [-1; 1] * e.r;
elseif strcmp(e.type, 'POLYLINE') && any(e.b)
    chord = vecnorm(diff(e.xy), 2, 2);
    box = box + [-1; 1] * max(abs(e.b(1:end - 1)) .* chord / 2);
elseif strcmp(e.type, 'TEXT')
    box(2, 2) = box(2, 2) + e.h;
end
end

function s = section(name, body)
s = [pair(0, 'SECTION'), pair(2, name), body, pair(0, 'ENDSEC')];
end

function s = table(name, rows)
s = [pair(0, 'TABLE'), pair(2, name), pair(70, sprintf('%d', numel(rows))), rows{:}, pair(0, 'ENDTAB')];
end

function s = point(code, xy)
% The groups of a point in the plane z = 0.
c = num(xy(:));
s = [pair(code, c{1}), pair(code + 10, c{2}), pair(code + 20, '0')];
end

function s = pair(code, value)
% One group: its code in three places and its value, a line each.
s = [sprintf('%3d\r\n', code), char(value), sprintf('\r\n')];
end

function s = num(v)
% Numbers as texts, a cell of the size of v: ten significant digits, never an exponent.
v(abs(v) < 1e-12) = 0;
s = arrayfun(@(x) sprintf('%.10g', x), v, 'UniformOutput', false);
long = contains(s, 'e');
s(long) = arrayfun(@(x) sprintf('%.12f', x), v(long), 'UniformOutput', false);
end

function s = escaped(text)
% The text in ASCII: \U+XXXX for the other characters, a caret followed by a space.
part = num2cell(strrep(text, '^', '^ '));
for k = find([part{:}] > 126)
    part{k} = sprintf('\\U+%04X', double(part{k}));
end
s = [part{:}];
end

function ok = isFinite(x)
ok = isnumeric(x) && isscalar(x) && isreal(x) && isfinite(x);
end

function ok = isPositive(x)
ok = isFinite(x) && x > 0;
end

function fail(varargin)
error('gbd:cad:dxf', varargin{:});
end
