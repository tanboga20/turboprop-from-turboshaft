function p = prim(type, varargin)
%PRIM The elements a sheet is drawn with: line, arc, circle and text.
%   p = gbd.cad.drw.prim('line', xy)                  xy [x1 y1; x2 y2]; the n rows of a
%                                                     path give its n - 1 lines
%   p = gbd.cad.drw.prim('circle', c, r)              centre [x y], radius
%   p = gbd.cad.drw.prim('arc', c, r, a0, a1)         anticlockwise from a0 to a1 [deg]
%   p = gbd.cad.drw.prim('text', at, s, h, anchor)    the text s of height h at [x y];
%                                                     anchor 'lb' when it is left out
%   p = gbd.cad.drw.prim(..., 'layer', name, 'lw', lw)   layer 'note', width 0.25 mm
%                                                     when they are left out
%   p = gbd.cad.drw.prim()                            no element (1x0)
%
%   Lengths in mm on the sheet, from its lower left corner, x to the right, y up. p is a
%   row struct array, so parts of a drawing join as [p, q]; every element has every
%   field:
%     type    'line', 'arc', 'circle' or 'text'
%     p       line: [x1 y1; x2 y2]; arc and circle: the centre; text: its anchor point
%     r       radius, a0, a1 the angles of an arc, 0 <= a0 < 360, a0 < a1 < a0 + 360
%     text    one line of text, h the height of its capital letters
%     anchor  which point of the text p is: 'l', 'c' or 'r' (left, centre, right), then
%             'b', 'm' or 't' (the base line, the middle and the top of the capitals)
%     layer   'border', 'title', 'gdt', 'note', 'table', 'balloon' or 'leader'; 'view' and
%             'dim' for the outlines and dimensions of the preview (viewPrims, dimPrims)
%     lw      width of the line
%   A field an element has no use for is [], in texts ''. A text at an angle has it in a0 [deg].
%   Error gbd:drw:prim for an element that is not as above.

LAYERS = {'border', 'title', 'gdt', 'note', 'table', 'balloon', 'leader', 'view', 'dim'};
FIELDS = {'type', 'p', 'r', 'a0', 'a1', 'text', 'h', 'anchor', 'layer', 'lw'};
if nargin == 0
    p = cell2struct(cell(numel(FIELDS), 1, 0), FIELDS, 1);
    return
end

COUNT = struct('line', 1, 'circle', 2, 'arc', 4, 'text', 4);      % arguments before the options
type = char(type);
if ~isfield(COUNT, type)
    fail('Unknown type of element: %s.', type);
end
if strcmp(type, 'text') && (numel(varargin) == 3 ...
        || (numel(varargin) > 3 && any(strcmp(varargin{4}, {'layer', 'lw'}))))
    varargin = [varargin(1:3), {'lb'}, varargin(4:end)];
end
n = COUNT.(type);
if numel(varargin) < n || mod(numel(varargin) - n, 2) ~= 0
    fail('A %s takes %d arguments and pairs of options after them.', type, n);
end
e = cell2struct({type; []; []; []; []; ''; []; ''; 'note'; 0.25}, FIELDS, 1);
for k = n + 1:2:numel(varargin)
    if ~any(strcmp(varargin{k}, {'layer', 'lw'}))
        fail('Unknown option of an element: %s.', char(varargin{k}));
    end
    e.(varargin{k}) = varargin{k + 1};
end
if ~any(strcmp(e.layer, LAYERS))
    fail('Unknown layer: %s.', char(e.layer));
end
positive(e.lw, 'line width');

xy = varargin{1};
if ~isnumeric(xy) || size(xy, 2) ~= 2 || ~all(isfinite(xy(:))) ...
        || (strcmp(type, 'line') && size(xy, 1) < 2) || (~strcmp(type, 'line') && size(xy, 1) ~= 1)
    fail('The points of a %s are finite and one to a row.', type);
end
if strcmp(type, 'line')
    p = repmat(e, 1, size(xy, 1) - 1);
    for k = 1:numel(p)
        p(k).p = xy(k:k + 1, :);
    end
    return
end
e.p = xy;
switch type
    case {'circle', 'arc'}
        e.r = positive(varargin{2}, 'radius');
        if strcmp(type, 'arc')
            a = [varargin{3:4}];
            if ~isnumeric(a) || numel(a) ~= 2 || ~all(isfinite(a)) || mod(a(2) - a(1), 360) == 0
                fail('An arc has two finite angles and is no full circle.');
            end
            e.a0 = mod(a(1), 360);
            e.a1 = e.a0 + mod(a(2) - a(1), 360);
        end
    case 'text'
        e.text = char(varargin{2});
        e.h = positive(varargin{3}, 'text height');
        e.anchor = char(varargin{4});
        if ~isrow(e.text) || any(e.text < ' ')
            fail('The text of an element is one line and not empty.');
        elseif isempty(regexp(e.anchor, '^[lcr][bmt]$', 'once'))
            fail('Unknown anchor of a text: %s.', e.anchor);
        end
end
p = e;
end

function x = positive(x, what)
if ~isnumeric(x) || ~isscalar(x) || ~isfinite(x) || x <= 0
    fail('The %s of an element is a positive number.', what);
end
end

function fail(varargin)
error('gbd:drw:prim', varargin{:});
end
