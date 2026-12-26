function p = titleBlock(rect, title, lang)
%TITLEBLOCK The title block of a sheet.
%   p = gbd.cad.drw.titleBlock(rect, title, lang) fills the box rect [x0 y0 x1 y1] [mm]
%   with the fields of title, their labels in lang, 'tr' or 'en':
%     name, partNo, material, scale ('1:2'), date, revision, sheet ('1/1'), rules (the
%                 version of the drawing rules)   texts in the language of the sheet
%     mass        a number [kg] or a text with its unit
%     standard    'ISO' or 'ASME', the standard of the tolerance frames (frame_rules.csv)
%   An empty field reads '–'. The fields for the names of who drew, checked and approved the
%   sheet stay empty: they are signed by hand. The sign of the first angle projection, the note of the
%   frame standard and the line that this is no production release are always there. p are
%   elements of gbd.cad.drw.prim on the layer 'title'.
%   Error gbd:drw:title for a box without a width or a height or an unknown standard.
%
%   The rows share the height of the box. The heights of the letters and the widths of the
%   lines are those of data/drawing/sheet.csv (gbd.cad.drw.rules: name and part number
%   text_title, the other values text_dim, labels and notes text_table); the letters are
%   lower where a row is low, and a long value is written lower until it fits its field.
%   The arrangement is an assumption of the app: the public preview of ISO 7200:2004
%   (cdn.standards.iteh.ai/samples/35446, read 2026-12-22) names the fields, not their
%   places.

R = gbd.cad.drw.rules();
mm = R.mm;
w = rect(3) - rect(1);
if ~(w > 0 && rect(4) > rect(2))
    error('gbd:drw:title', 'The box of the title block has no width or no height.');
elseif ~any(strcmp(title.standard, {'ISO', 'ASME'}))
    error('gbd:drw:title', 'Unknown standard of the tolerance frames: %s.', char(title.standard));
end
str = @(key) gbd.ui.str(['drwtitle_' key], lang);
prim = @gbd.cad.drw.prim;
if isnumeric(title.mass) && isscalar(title.mass) && isfinite(title.mass)
    title.mass = [gbd.ui.fmt(title.mass, lang, 'Significant', 4) ' kg'];
elseif isnumeric(title.mass)
    title.mass = '';
end

% the fields: row from the top, from and to in parts of the width, key of its label, value
FIELDS = {
    1, 0.00, 0.58, 'name',       title.name
    1, 0.58, 1.00, 'part_no',    title.partNo
    2, 0.00, 0.38, 'material',   title.material
    2, 0.38, 0.58, 'mass',       title.mass
    2, 0.58, 0.76, 'scale',      title.scale
    3, 0.00, 0.20, 'date',       title.date
    3, 0.20, 0.38, 'revision',   title.revision
    3, 0.38, 0.58, 'sheet',      title.sheet
    3, 0.58, 0.76, 'rules',      title.rules
    4, 0.00, 0.34, 'drawn',      ' '
    4, 0.34, 0.67, 'checked',    ' '
    4, 0.67, 1.00, 'approved',   ' '
    };
SIGN = [0.76 1];                                    % rows 2 and 3
NOTES = {0, 0.45, str(['standard_' lower(title.standard)]); 0.45, 1, str('disclaimer')};  % row 5
share = [1.25 1 1 1 0.45];
edge = rect(4) - (rect(4) - rect(2)) * [0, cumsum(share)] / sum(share);     % rows from the top
edge(end) = rect(2);
pad = min(1.5, 0.02 * w);

p = [prim('line', rect([1 2; 3 2; 3 4; 1 4; 1 2]), 'layer', 'title', 'lw', mm.line_thick), ...
    inner([0 1], edge([2 2])), inner([0 SIGN(1)], edge([3 3])), inner([0 1], edge([4 4])), ...
    inner(SIGN([1 1]), edge([4 2])), inner([0 1], edge([5 5])), inner(NOTES{2, 1} * [1 1], edge([6 5]))];
for k = 1:size(FIELDS, 1)
    [row, from, to, key, s] = FIELDS{k, :};
    [low, high] = deal(edge(row + 1), edge(row));
    if from > 0
        p = [p, inner([from from], [low high])]; %#ok<AGROW>
    end
    tallest = mm.text_dim;
    if row == 1
        tallest = mm.text_title;
    end
    p = [p, label(from, to, low, high, str(key))]; %#ok<AGROW>
    if row == 4
        continue
    end
    p = [p, value(from, to, low + 0.07 * (high - low), min(tallest, 0.35 * (high - low)), s)]; %#ok<AGROW>
end

% the sign of the projection beside its label
[low, high] = deal(edge(4), edge(2));
p = [p, label(SIGN(1), SIGN(2), edge(3), edge(2), str('projection'))];
space = [(SIGN(2) - SIGN(1)) * w - 2 * pad, 0.68 * (high - low)];
[~, wide] = gbd.cad.drw.projectionSymbol(0, 0, 1);
s = min(space(2), space(1) / wide);
p = [p, gbd.cad.drw.projectionSymbol(rect(1) + mean(SIGN) * w - s * wide / 2, ...
    low + 0.04 * (high - low) + (space(2) - s) / 2, s)];

% the notes, in the middle of their row
[low, high] = deal(edge(6), edge(5));
for k = 1:2
    h = min(mm.text_table, 0.5 * (high - low));
    p = [p, value(NOTES{k, 1}, NOTES{k, 2}, (low + high) / 2 - 0.8 * h, h, NOTES{k, 3})]; %#ok<AGROW>
end

    function q = inner(x, y)
        % a line inside the box, its x in parts of the width
        q = prim('line', [rect(1) + x(:) * w, y(:)], 'layer', 'title', 'lw', mm.line_thin);
    end

    function q = label(from, to, low, high, s)
        % the label of a field, under its upper line
        tall = fitted(from, to, min(mm.text_table, 0.21 * (high - low)), s);
        q = prim('text', [rect(1) + from * w + pad, high - 1.4 * tall], s, tall, 'lb', 'layer', 'title', 'lw', mm.line_thin);
    end

    function q = value(from, to, y, h, s)
        % the value of a field, its tails above y
        s = char(string(s));
        if isempty(strtrim(s))
            s = '–';
        end
        h = fitted(from, to, h, s);
        q = prim('text', [rect(1) + from * w + pad, y + 0.3 * h], s, h, 'lb', 'layer', 'title', 'lw', mm.line_thin);
    end

    function h = fitted(from, to, h, s)
        % the height h, lower when s would be wider than its field
        h = min(h, ((to - from) * w - 2 * pad) / gbd.cad.drw.textWidth(s, 1));
    end
end
