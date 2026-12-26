function [e, msg] = entity(type, geom, props, layer)
%ENTITY One entity of a drawing, checked and in its one form.
%   [e, msg] = gbd.sketch.entity(type, geom, props, layer) has the fields id (0 until it is
%   put into a drawing), type, layer (a name; '' when left out), geom (numbers: points
%   [x y] one to a row, radii and heights in mm, angles in degrees, anticlockwise from the x
%   axis) and props (words and values). Fields left out get the values in brackets:
%     'line'      geom p 2x2
%     'polyline'  p Kx2, b Kx1 bulge of the piece from each corner (0, a straight one; the
%                 tangent of a quarter of the arc's angle, above zero when it turns left),
%                 closed (false)
%     'circle'    p centre, r
%     'arc'       p centre, r, a0, a1: anticlockwise from a0 to a1
%     'point'     p
%     'text'      p, h height of the capitals (3.5), dir the angle it is written at (0);
%                 props text, anchor ('lb'; as in gbd.cad.drw.prim)
%     'leader'    p Kx2, the tip first, h; props text (''), tip ('arrow', 'dot' or 'none')
%     'dim'       a dimension; p the measured points, at where its line and text stand, dir
%                 angle of a linear one (0), h, ref Kx2 what it measures (zeros: nothing);
%                 props kind, text ('' shows the measured value), before, after, driving
%                 (false), target (NaN). kind
%                   'linear', 'aligned'     p [from; to]
%                   'radius', 'diameter'    p [centre; a point of the circle]
%                   'angle'                 p [corner; a point of each leg]
%     'gdt'       a tolerance frame; p its lower left corner, h, leader Kx2 (none);
%                 props characteristic, value [mm], zone, modifier, datums (cellstr), isSize
%                 (true), under the rules of gbd.calc.gdt.frame
%     'datum'     p on the feature, dir the way to the letter (90), h; props letter
%     'surface'   p on the surface, h; props Ra [µm]
%     'hatch'     the lines that mark a cut face; p Kx2 and b Kx1 the corners and bulges of its
%                 closed outlines, loop Kx1 the outline each belongs to (1 outside, the others
%                 holes in it), at a point inside, from the ids of the entities around it,
%                 angle of its lines (45), gap between them on the paper (3 mm);
%                 props pattern 'lines' or 'cross'
%     'block'     a block placed in the drawing; p, angle (0), scale (1), flip (false;
%                 mirrored about its x axis before it is turned); props name
%   A row [id n] of ref names a place of an entity: n from 1 an end or corner, 0 the centre,
%   below 0 the centre of the arc piece -n of a polyline; for an angle, piece n.
%   Any other field of props (key, the drawing plan's key of a dimension) is kept: a text, a
%   row of numbers or a row of texts.
%   msg (gbd.sketch.refusal) says why the values make no entity: no number, no length, a
%   radius of zero ...; e is [] then. A corner that repeats the one before it is dropped,
%   and a polyline of more than two pieces that ends where it began is closed.
%   h and gap are mm on the paper (gbd.sketch.paper), everything else mm of the drawing.
%   Text height 3.5 mm: assumption of the app, as on its sheets. Hatch lines 3 mm apart, as
%   there too (gbd.cad.drw.viewPrims). Coordinates end at 1e6 mm,
%   so that the 1e-9 mm within which two points are one stay above the rounding.

if nargin < 2 || ~isstruct(geom) || ~isscalar(geom)
    geom = struct();
end
if nargin < 3 || ~isstruct(props) || ~isscalar(props)
    props = struct();
end
if nargin < 4
    layer = '';
end
H = 3.5;
SAME = 1e-9;
type = char(type);
no = @gbd.sketch.refusal;
msg = no();
g = struct();
q = struct();
switch type
    case 'line'
        g.p = points(geom, 'p', 2);
        if ~isempty(g.p) && norm(g.p(2, :) - g.p(1, :)) <= SAME
            msg = no('length');
        end
    case 'polyline'
        [g, msg] = polyline(geom, SAME);
    case 'circle'
        g = struct('p', points(geom, 'p', 1), 'r', number(geom, 'r', NaN));
    case 'arc'
        g = struct('p', points(geom, 'p', 1), 'r', number(geom, 'r', NaN), ...
            'a0', number(geom, 'a0', NaN), 'a1', number(geom, 'a1', NaN));
        if g.a0 == g.a1
            msg = no('length');
        end
    case 'point'
        g.p = points(geom, 'p', 1);
    case 'text'
        g = struct('p', points(geom, 'p', 1), 'h', number(geom, 'h', H), 'dir', number(geom, 'dir', 0));
        q = struct('text', word(props, 'text', ''), 'anchor', word(props, 'anchor', 'lb'));
        if ~writable(q.text) || isempty(strtrim(q.text))
            msg = no('text');
        elseif isempty(regexp(q.anchor, '^[lcr][bmt]$', 'once'))
            q.anchor = 'lb';
        end
    case 'leader'
        g = struct('p', points(geom, 'p', [2 Inf]), 'h', number(geom, 'h', H));
        q = struct('text', word(props, 'text', ''), 'tip', word(props, 'tip', 'arrow'));
        if ~any(strcmp(q.tip, {'arrow', 'dot', 'none'}))
            q.tip = 'arrow';
        end
        if ~writable(q.text)
            msg = no('text');
        elseif ~isempty(g.p) && any(vecnorm(diff(g.p), 2, 2) <= SAME)
            msg = no('length');
        end
    case 'dim'
        [g, q, msg] = dimension(geom, props, H, SAME);
    case 'gdt'
        [g, q, msg] = tolerance(geom, props, H);
    case 'datum'
        g = struct('p', points(geom, 'p', 1), 'dir', number(geom, 'dir', 90), 'h', number(geom, 'h', H));
        q.letter = upper(word(props, 'letter', ''));
        if isempty(regexp(q.letter, '^[A-HJ-NPR-Z]$', 'once'))
            msg = no('letter');
        end
    case 'surface'
        g = struct('p', points(geom, 'p', 1), 'h', number(geom, 'h', H));
        q.Ra = number(props, 'Ra', NaN);
        if ~(q.Ra > 0)
            msg = no('roughness');
        end
    case 'hatch'
        [g, q, msg] = hatch(geom, props);
    case 'block'
        g = struct('p', points(geom, 'p', 1), 'angle', number(geom, 'angle', 0), ...
            'scale', number(geom, 'scale', 1), 'flip', flag(geom, 'flip', false));
        q.name = word(props, 'name', '');
        if ~(g.scale > 0)
            msg = no('factor');
        end
    otherwise
        error('gbd:sketch:type', 'Unknown type of entity: %s.', type);
end
e = [];
if ~isempty(msg)
    return
end
msg = numbersOf(g);
if ~isempty(msg)
    return
end
[q, msg] = others(q, props);
if isempty(msg)
    e = struct('id', 0, 'type', type, 'layer', char(layer), 'geom', g, 'props', q);
end
end

function [g, msg] = polyline(geom, SAME)
% Corners, bulges and the closing of a polyline, without pieces of no length.
msg = gbd.sketch.refusal();
p = points(geom, 'p', [2 Inf]);
K = size(p, 1);
b = zeros(K, 1);
if isfield(geom, 'b') && ~isempty(geom.b)
    b = double(geom.b(:));
end
closed = flag(geom, 'closed', false);
g = struct('p', p, 'b', b, 'closed', closed);
if K == 0 || numel(b) ~= K || ~all(isfinite(b)) || ~all(isfinite(p(:))) || any(abs(b) > 100)
    g.p = [];
    return
end
away = [vecnorm(diff(p), 2, 2) > SAME; true];       % a piece of no length goes with its corner
p = p(away, :);
b = b(away);
if size(p, 1) > 1 && norm(p(end, :) - p(1, :)) <= SAME && (closed || size(p, 1) > 3)
    closed = true;
    p(end, :) = [];
    b(end) = [];
end
if size(p, 1) < 2
    msg = gbd.sketch.refusal('length');
    return
end
if closed && size(p, 1) == 2 && all(b == 0)
    closed = false;                                 % there and back along one line
end
if ~closed
    b(end) = 0;
end
g = struct('p', p, 'b', b, 'closed', closed);
end

function [g, q, msg] = dimension(geom, props, H, SAME)
% A dimension: as many measured points as its kind asks for, no two of them one.
msg = gbd.sketch.refusal();
kind = word(props, 'kind', 'linear');
if ~any(strcmp(kind, {'linear', 'aligned', 'radius', 'diameter', 'angle'}))
    error('gbd:sketch:type', 'Unknown kind of dimension: %s.', kind);
end
n = 2 + strcmp(kind, 'angle');
g = struct('p', points(geom, 'p', n), 'at', points(geom, 'at', 1), 'dir', number(geom, 'dir', 0), ...
    'h', number(geom, 'h', H), 'ref', zeros(n, 2));
if isfield(geom, 'ref') && isequal(size(geom.ref), [n 2]) && all(isfinite(geom.ref(:)))
    g.ref = double(geom.ref);
end
before = struct('linear', '', 'aligned', '', 'radius', 'R', 'diameter', 'Ø', 'angle', '');
after = struct('linear', '', 'aligned', '', 'radius', '', 'diameter', '', 'angle', '°');
q = struct('kind', kind, 'text', word(props, 'text', ''), 'before', word(props, 'before', before.(kind)), ...
    'after', word(props, 'after', after.(kind)), 'driving', flag(props, 'driving', false), ...
    'target', number(props, 'target', NaN));
if ~writable([q.before, q.text, q.after])
    msg = gbd.sketch.refusal('text');
elseif ~isempty(g.p) && ~isempty(g.at)
    d = vecnorm(g.p(2:end, :) - g.p(1, :), 2, 2);
    if any(d <= SAME) || (strcmp(kind, 'linear') ...
            && abs((g.p(2, :) - g.p(1, :)) * [cosd(g.dir); sind(g.dir)]) <= SAME)
        msg = gbd.sketch.refusal('length');
    elseif strcmp(kind, 'angle') && norm(g.at - g.p(1, :)) <= SAME
        msg = gbd.sketch.refusal('length');
    end
end
end

function [g, q, msg] = tolerance(geom, props, H)
% A tolerance frame that follows the rules of its characteristic.
msg = gbd.sketch.refusal();
g = struct('p', points(geom, 'p', 1), 'h', number(geom, 'h', H), 'leader', zeros(0, 2));
if isfield(geom, 'leader') && ~isempty(geom.leader)
    g.leader = points(geom, 'leader', [2 Inf]);
    if isempty(g.leader)
        g.p = [];
    end
end
datums = {};
if isfield(props, 'datums') && ~isempty(props.datums)
    datums = reshape(cellstr(props.datums), 1, []);
end
q = struct('characteristic', word(props, 'characteristic', ''), 'value', number(props, 'value', NaN), ...
    'zone', word(props, 'zone', 'width'), 'modifier', word(props, 'modifier', 'none'), ...
    'datums', {datums}, 'isSize', flag(props, 'isSize', true));
R = gbd.calc.gdt.rules();
if ~any(R.characteristic == q.characteristic) || ~any(strcmp(q.zone, {'dia', 'width'})) ...
        || ~any(strcmp(q.modifier, {'none', 'mmc', 'lmc'}))
    msg = gbd.sketch.refusal('characteristic');
elseif isnan(q.value)
    msg = gbd.sketch.refusal('number');
else
    C = gbd.calc.gdt.frame(q.characteristic, q.value, q.zone, q.modifier, datums, q.isSize);
    if ~isempty(C.errors)
        one = C.errors(1);
        msg = gbd.sketch.refusal('rule', strcat(one.msg, {' '}, one.action));
        msg.key = one.code;
    end
end
end

function [g, q, msg] = hatch(geom, props)
% A hatch: outlines of two corners or more, each with a straight or a round piece to the next.
msg = gbd.sketch.refusal();
p = points(geom, 'p', [2 Inf]);
K = size(p, 1);
[b, loop, from] = deal(zeros(K, 1), ones(K, 1), zeros(1, 0));
if isfield(geom, 'b') && isnumeric(geom.b) && numel(geom.b) == K
    b = double(geom.b(:));
end
if isfield(geom, 'loop') && isnumeric(geom.loop) && numel(geom.loop) == K
    loop = double(geom.loop(:));
end
if isfield(geom, 'from') && isnumeric(geom.from)
    from = reshape(double(geom.from), 1, []);
end
g = struct('p', p, 'b', b, 'loop', loop, 'at', points(geom, 'at', 1), 'from', from, ...
    'angle', number(geom, 'angle', 45), 'gap', number(geom, 'gap', 3));
q = struct('pattern', word(props, 'pattern', 'lines'));
n = accumarray(max(1, round(loop)), 1);
if ~any(strcmp(q.pattern, {'lines', 'cross'}))
    q.pattern = 'lines';
end
if K > 0 && (~isequal(loop, sort(round(loop))) || loop(1) ~= 1 || any(n < 2) || any(abs(b) > 100))
    msg = gbd.sketch.refusal('hatch_open');
elseif ~(g.gap >= 0.3)
    msg = gbd.sketch.refusal('hatch_gap', 0.3);
end
end

function [q, msg] = others(q, props)
% The fields of props the type does not know, after those it knows.
msg = gbd.sketch.refusal();
for f = reshape(setdiff(fieldnames(props), fieldnames(q), 'stable'), 1, [])
    v = props.(f{1});
    if isstring(v)
        v = cellstr(v);
        if isscalar(v)
            v = v{1};
        end
    end
    if ischar(v) && (isrow(v) || isempty(v))
        q.(f{1}) = reshape(v, 1, []);
        if isempty(v)
            q.(f{1}) = '';
        end
    elseif (isnumeric(v) || islogical(v)) && isreal(v) && all(isfinite(v(:)))
        q.(f{1}) = reshape(double(v), 1, []);
        if isempty(v)
            q.(f{1}) = [];
        end
    elseif iscellstr(v)
        q.(f{1}) = reshape(v, 1, []);
    else
        msg = gbd.sketch.refusal('property', f{1});
        return
    end
end
end

function msg = numbersOf(g)
% Every number of geom is there and finite, sizes above zero, points within reach.
REACH = 1e6;
msg = gbd.sketch.refusal();
for f = reshape(fieldnames(g), 1, [])
    v = g.(f{1});
    if (isempty(v) && ~any(strcmp(f{1}, {'leader', 'from'}))) || ~all(isfinite(v(:)))
        msg = gbd.sketch.refusal('number');
        return
    end
end
for f = {'p', 'at', 'leader', 'r', 'h'}
    if isfield(g, f{1}) && any(abs(g.(f{1})(:)) > REACH)
        msg = gbd.sketch.refusal('far', REACH);
        return
    end
end
if isfield(g, 'r') && ~(g.r > 1e-9)
    msg = gbd.sketch.refusal('radius');
elseif isfield(g, 'h') && ~(g.h > 0)
    msg = gbd.sketch.refusal('height');
end
end

function p = points(s, name, n)
% The points s.(name), one to a row, [] when they are not n of them (n [least most]).
p = [];
if ~isfield(s, name) || ~(isnumeric(s.(name)) && isreal(s.(name)))
    return
end
v = double(s.(name));
if numel(v) == 2
    v = reshape(v, 1, 2);
end
if size(v, 2) == 2 && ismatrix(v) && size(v, 1) >= n(1) && size(v, 1) <= n(end)
    p = v;
end
end

function v = number(s, name, default)
% The number s.(name), the default when the field is missing, NaN when it is no number.
v = default;
if isfield(s, name)
    v = s.(name);
    if (isnumeric(v) || islogical(v)) && isscalar(v) && isreal(v)
        v = double(v);
    else
        v = NaN;
    end
end
end

function v = flag(s, name, default)
% The switch s.(name) as a logical.
v = default;
if isfield(s, name) && isscalar(s.(name)) && (isnumeric(s.(name)) || islogical(s.(name)))
    v = s.(name) ~= 0;
end
end

function v = word(s, name, default)
% The text s.(name) as a char row, '' for an empty one.
v = default;
if isfield(s, name) && (ischar(s.(name)) || isstring(s.(name)))
    v = strjoin(reshape(cellstr(s.(name)), 1, []), ' ');
    if isempty(v)
        v = '';
    end
end
end

function ok = writable(s)
% A text a DXF file takes: one line, at most 255 characters, \U+XXXX counted as seven.
ok = all(s >= 32) && numel(s) + 6 * nnz(s > 126) + nnz(s == '^') <= 255;
end
