function [E, T] = read(file)
%READ The entities and layers of an ASCII DXF file of AutoCAD Release 12.
%   [E, T] = gbd.cad.dxf.read(file) reads what gbd.cad.dxf.write writes, for the checks of
%   a written file. It is no general reader: other entity types, blocks and bulges of
%   polylines are left out.
%     E  1xK struct array with the fields of write's D.entities: type, layer, xy, r, a0,
%        a1, text, h; a closed polyline repeats its first row at the end
%     T  version ('AC1009'), ltscale, extents ([xmin ymin; xmax ymax], [] without them),
%        layers (name, color, ltype) and ltypes (name, length, pattern: dashes above, gaps
%        below zero)
%   Error gbd:cad:dxf for a file that is no series of group codes and values, or that does
%   not end with EOF.

lines = regexp(fileread(file), '\r?\n', 'split');
if isempty(lines{end})
    lines(end) = [];
end
codes = str2double(lines(1:2:end));
values = lines(2:2:end);
if numel(codes) ~= numel(values) || any(isnan(codes)) || isempty(codes) ...
        || codes(end) ~= 0 || ~strcmp(values{end}, 'EOF')
    error('gbd:cad:dxf', '%s is no complete DXF file.', file);
end

T = struct('version', '', 'ltscale', 1, 'extents', [], ...
    'layers', reshape(struct('name', {}, 'color', {}, 'ltype', {}), 1, 0), ...
    'ltypes', reshape(struct('name', {}, 'length', {}, 'pattern', {}), 1, 0));
at = @(name) find(codes == 9 & strcmp(values, name), 1);
if ~isempty(at('$ACADVER'))
    T.version = values{at('$ACADVER') + 1};
end
if ~isempty(at('$LTSCALE'))
    T.ltscale = str2double(values{at('$LTSCALE') + 1});
end
if ~isempty(at('$EXTMIN')) && ~isempty(at('$EXTMAX'))
    T.extents = str2double(values([at('$EXTMIN') + [1 2]; at('$EXTMAX') + [1 2]]));
end

E = reshape(struct('type', {}, 'layer', {}, 'xy', {}, 'r', {}, 'a0', {}, 'a1', {}, ...
    'text', {}, 'h', {}), 1, 0);
start = find(codes == 0);
kind = values(start);
stop = [start(2:end) - 1, numel(codes)];
k = 1;
while k <= numel(start)
    last = k;
    if strcmp(kind{k}, 'POLYLINE')
        last = k + find(strcmp(kind(k + 1:end), 'SEQEND'), 1);
    end
    own = start(k) + 1:stop(k);
    e = struct('type', kind{k}, 'layer', text(own, 8), 'xy', [], 'r', [], 'a0', [], 'a1', [], ...
        'text', '', 'h', []);
    switch kind{k}
        case 'LTYPE'
            T.ltypes(end + 1) = struct('name', text(own, 2), 'length', number(own, 40), ...
                'pattern', number(own, 49));
        case 'LAYER'
            T.layers(end + 1) = struct('name', text(own, 2), 'color', number(own, 62), ...
                'ltype', text(own, 6));
        case 'LINE'
            e.xy = [number(own, 10), number(own, 20); number(own, 11), number(own, 21)];
            E(end + 1) = e; %#ok<AGROW>
        case {'CIRCLE', 'ARC'}
            e.xy = [number(own, 10), number(own, 20)];
            e.r = number(own, 40);
            e.a0 = number(own, 50);
            e.a1 = number(own, 51);
            E(end + 1) = e; %#ok<AGROW>
        case 'TEXT'
            e.xy = [number(own, 10), number(own, 20)];
            e.h = number(own, 40);
            e.text = unescaped(text(own, 1));
            E(end + 1) = e; %#ok<AGROW>
        case 'POLYLINE'
            vertices = start(k + 1):start(last) - 1;
            e.xy = [number(vertices, 10).', number(vertices, 20).'];
            if bitand(number(own, 70), 1)
                e.xy(end + 1, :) = e.xy(1, :);
            end
            E(end + 1) = e; %#ok<AGROW>
    end
    k = last + 1;
end

    function v = number(rows, code)
    % The values of a group code in these rows as numbers, [] for none.
        v = str2double(values(rows(codes(rows) == code)));
        if isempty(v)
            v = [];
        end
    end

    function s = text(rows, code)
    % The value of a group code in these rows, '' for none.
        s = [values{rows(find(codes(rows) == code, 1))}];
        if isempty(s)
            s = '';
        end
    end
end

function s = unescaped(s)
% \U+XXXX and '^ ' back to their characters.
[hex, rest] = regexp(s, '\\U\+([0-9A-F]{4})', 'tokens', 'split');
hex = cellfun(@(h) char(hex2dec(h{1})), hex, 'UniformOutput', false);
s = strjoin(rest, hex);
s = strrep(s, '^ ', '^');
end
