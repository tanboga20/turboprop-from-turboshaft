function S = readSheetFile(file)
%READSHEETFILE The records of a sheet's data file (gbd.cad.drw.sheetFile).
%   S = gbd.cad.drw.readSheetFile(file): id, catiaPaper, scale, lang and gdtMode of the sheet, and
%   the struct arrays (1xn, 1x0 without a record)
%     views    name, type, parent, letter, hv (1x6), origin (1x2), scale, cut (2x2, [] without
%              one), box (1x4, [] without one), behind
%     axes     view, type ('line' or 'circle'), p ([h1 v1; h2 v2] or [h v]), r
%     dims     id, view, kind, dir, a, b, place, nominal, before, after, basic, text, h, textAt,
%              turned
%     frames   key, view, characteristic, zone, value_mm, modifier, datumRefs (cellstr), at,
%              leader (nx2)
%     prims    as gbd.cad.drw.prim
%   Error gbd:drw:sheetFile for a file without a record 'sheet' or with an unknown one.

rows = cellstr(readlines(file, 'Encoding', 'UTF-8', 'EmptyLineRule', 'skip')).';
rows = cellfun(@(r) strsplit(r, '\t', 'CollapseDelimiters', false), rows, 'UniformOutput', false);
kinds = cellfun(@(r) r{1}, rows, 'UniformOutput', false);
known = {'sheet', 'view', 'axis', 'edge', 'dim', 'frame', 'prim'};
wrong = setdiff(kinds, known);
if ~isempty(wrong) || nnz(strcmp(kinds, 'sheet')) ~= 1
    error('gbd:drw:sheetFile', '%s is not the data file of a sheet.', char(file));
end
r = rows{strcmp(kinds, 'sheet')};
S = struct('id', r{2}, 'catiaPaper', num(r{3}), 'scale', num(r{4}), 'lang', r{5}, 'gdtMode', r{6});
S.views = each('view', @(r) struct('name', r{2}, 'type', r{3}, 'parent', r{4}, 'letter', r{5}, 'hv', num(r{6:11}), ...
    'origin', num(r{12:13}), 'scale', num(r{14}), 'cut', given(reshape(num(r{15:18}), 2, 2).'), ...
    'box', given(num(r{19:22})), 'behind', num(r{23}) == 1));
S.axes = each('axis', @axisOf);
S.edges = each('edge', @(r) struct('view', r{2}, 'p', reshape(num(r{3:6}), 2, 2).'));
S.dims = each('dim', @(r) struct('id', r{2}, 'view', r{3}, 'kind', r{4}, 'dir', r{5}, 'a', num(r{6:7}), 'b', num(r{8:9}), ...
    'place', num(r{10:11}), 'nominal', num(r{12}), 'before', r{13}, 'after', r{14}, 'basic', num(r{15}) == 1, ...
    'text', r{16}, 'h', num(r{17}), 'textAt', num(r{18:19}), 'turned', num(r{20}) == 1));
S.frames = each('frame', @(r) struct('key', r{2}, 'view', r{3}, 'characteristic', r{4}, 'zone', r{5}, ...
    'value_mm', num(r{6}), 'modifier', r{7}, 'datumRefs', {refs(r{8})}, 'at', num(r{9:10}), ...
    'leader', reshape(sscanf(r{11}, '%f'), 2, []).'));
S.prims = each('prim', @primOf);

    function s = each(kind, make)
        s = cellfun(make, rows(strcmp(kinds, kind)), 'UniformOutput', false);
        s = [s{:}];
        if isempty(s)
            s = struct([]);
        end
    end
end

function s = axisOf(r)
s = struct('view', r{2}, 'type', r{3}, 'p', num(r{4:5}), 'r', []);
if strcmp(s.type, 'line')
    s.p = [s.p; num(r{6:7})];
else
    s.r = num(r{6});
end
end

function p = primOf(r)
p = struct('type', r{2}, 'p', given([num(r{3:4}); num(r{5:6})]), 'r', given(num(r{7})), 'a0', given(num(r{8})), ...
    'a1', given(num(r{9})), 'text', r{14}, 'h', given(num(r{10})), 'anchor', r{11}, 'layer', r{12}, 'lw', num(r{13}));
end

function x = num(varargin)
x = str2double(varargin);                  % an empty field is NaN
end

function x = given(x)
x = x(~any(isnan(x), 2), :);
if isempty(x)
    x = [];
end
end

function c = refs(s)
c = cell(1, 0);
if ~isempty(s)
    c = strsplit(s, '|');
end
end
