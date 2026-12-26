function txt = sheetRecords(sheet)
%SHEETRECORDS A sheet as the text from which catdraw.vbs makes the CATDrawing.
%   txt = gbd.cad.drw.sheetRecords(sheet), sheet of gbd.cad.drawingPlan. gbd.cad.drw.sheetFile
%   writes it into the file '<id>.sheet.tsv', in UTF-8 without a byte order mark, one record a line (CR LF), its fields separated
%   by tabs, numbers as %.10g. The records, in this order:
%     sheet   id, catiaPaper, scale, lang, gdtMode (gbd.cad.drw.gdtMode, or sheet.gdtMode)
%     view    name, type, parent, letter, hv (6), origin x y, scale, cut x1 y1 x2 y2 in the parent [mm of
%             the part], box h0 v0 h1 v1 (what a partial section or a detail shows; empty for
%             the others), behind (1 when the edges behind the cut are drawn)
%     axis    view, 'line' h1 v1 h2 v2 or 'circle' h v r, the centre lines [mm of the part]
%     edge    view, h1 v1 h2 v2, the edges of bolts, pins and rings, which the assembly of CATIA
%             does not have [mm of the part]
%     dim     id, view, kind, dir, a h v, b h v [mm of the part], place x y (where the value stands on
%             the dimension line, or the bend of a leader), nominal [mm], before, after, basic (1 or 0), text, h, at x y (the middle of
%             the text), turned (1 or 0)
%     frame   key, view, characteristic, zone, value [mm], modifier, datums ('A|B'), at x y,
%             leader ('x y x y ...')
%     prim    type, x1, y1, x2, y2, r, a0, a1, h, anchor, layer, lw, text (gbd.cad.drw.prim)
%   Places are in mm on the sheet where nothing else is said. The assembly shows the cut faces
%   alone, as its sheet does; the section of a part has the edges behind the cut.
%   gbd.cad.drw.readSheetFile reads the file.

out = @(varargin) strjoin(cellfun(@field, varargin, 'UniformOutput', false), sprintf('\t'));
mode = gbd.cad.drw.gdtMode();
if isfield(sheet, 'gdtMode') && ~isempty(sheet.gdtMode)
    mode = sheet.gdtMode;
end
mm = gbd.cad.drw.rules().mm;
row = {out('sheet', sheet.id, sheet.catiaPaper, sheet.scale, sheet.lang, mode)};
for v = reshape(sheet.views, 1, [])
    cut = v.cut;
    if isempty(cut)
        cut = nan(2);
    end
    box = v.box2;
    if ~isempty(v.clip)
        box = [min(v.mask(:, 1)) - 5, v.clip(1), max(v.mask(:, 3)) + 5, v.clip(2)];
    elseif isempty(box)
        box = nan(1, 4);
    end
    letter = v.(['label_' sheet.lang]);
    row{end + 1} = out('view', v.name, v.type, v.parent, letter(1:min(1, end)), v.hv, v.origin, v.scale, ...
        reshape(cut.', 1, []), box, ~strcmp(sheet.kind, 'assembly')); %#ok<AGROW>
end
for v = reshape(sheet.views, 1, [])
    for e = v.outline(strcmp({v.outline.style}, 'centre'))
        if strcmp(e.type, 'line')          % 3 mm beyond what it is the axis of
            q = e.p + [-1; 1] * 3 / v.scale * diff(e.p) / norm(diff(e.p));
            row{end + 1} = out('axis', v.name, 'line', reshape(q.', 1, [])); %#ok<AGROW>
        else
            row{end + 1} = out('axis', v.name, 'circle', e.p, e.r); %#ok<AGROW>
        end
    end
    for q = v.added.'
        row{end + 1} = out('edge', v.name, q.'); %#ok<AGROW>
    end
end
for d = reshape(sheet.dims, 1, [])
    [a, b, place] = measured(d, sheet.views(strcmp({sheet.views.name}, d.view)));
    row{end + 1} = out('dim', d.id, d.view, d.kind, d.dir, a, b, place, d.nominal, d.before, d.after, ...
        d.basic, d.text, mm.text_dim, d.textAt, d.turned); %#ok<AGROW>
end
for f = reshape(sheet.frames, 1, [])
    path = f.leader.';
    row{end + 1} = out('frame', f.key, f.view, f.characteristic, f.zone, f.value_mm, f.modifier, ...
        strjoin(cellstr(f.datumRefs), '|'), f.at, strtrim(sprintf('%.10g ', path))); %#ok<AGROW>
end
for p = reshape(sheet.prims, 1, [])
    q = [p.p(1, :), nan(1, 2)];
    if strcmp(p.type, 'line')
        q = reshape(p.p.', 1, []);
    end
    row{end + 1} = out('prim', p.type, q, one(p.r), one(p.a0), one(p.a1), one(p.h), p.anchor, p.layer, p.lw, ...
        p.text); %#ok<AGROW>
end
txt = strjoin([row, {''}], sprintf('\r\n'));
end

function [a, b, place] = measured(d, view)
% The two points the dimension d measures, of those it may take, and the place of its value on
% the dimension line, beside which the text stands. A circle: the one the leader points to, and
% the bend of its leader, which goes on level under the text. Else
% the points nearest to the dimension line, on it where it crosses the part.
place = d.textAt;
if ismember(d.kind, {'radius', 'hole'})
    tip = (d.tips(1, :) - view.origin) / view.scale;
    [~, k] = min(abs(vecnorm(tip - d.a, 2, 2) - vecnorm(d.b - d.a, 2, 2)));
    [a, b] = deal(d.a(k, :), d.b(k, :));
    place = d.line(2, :);
    return
end
i = 1 + strcmp(d.dir, 'h');                % the coordinate all points of the dimension line share
place(i) = d.line(1, i);
at = (place(i) - view.origin(i)) / view.scale;
[a, b] = deal(nearest(d.a, i, at), nearest(d.b, i, at));
end

function q = nearest(q, i, at)
if isnan(q(1, i)) || at > min(q(:, i)) && at < max(q(:, i))      % NaN: a size inside the view, at any height
    q = q(1, :);
    q(i) = at;
else
    [~, k] = min(abs(q(:, i) - at));
    q = q(k, :);
end
end

function x = one(x)
if isempty(x)
    x = NaN;
end
end

function s = field(x)
% One value or several as fields, nothing for a NaN.
if isnumeric(x) || islogical(x)
    s = arrayfun(@(y) sprintf('%.10g', y), double(x), 'UniformOutput', false);
    s(isnan(double(x))) = {''};
    s = strjoin(s, sprintf('\t'));
else
    s = gbd.cad.drw.sheetText(x);
    if ~isempty(x) && (x(1) == ' ' || x(end) == ' ')   % the space before ' H7' stays
        s = regexprep(x, '[\t\r\n]', ' ');
    end
end
end
