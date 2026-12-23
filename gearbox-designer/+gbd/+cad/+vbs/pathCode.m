function s = pathCode(path)
%PATHCODE A closed path as the VBScript array the routines of catlib.vbs draw.
%   s = gbd.cad.vbs.pathCode(seg)      a path of gbd.cad.profileArea: the profile (r, z) of
%                                      a revolved body or an outline [x y]
%   s = gbd.cad.vbs.pathCode(tool)     tool.points and tool.edges, the cutter of a tooth
%                                      space (tool and toolEdges of gbd.cad.toothSpace)
%
%   One edge per line: Array("line", u1, v1, u2, v2), Array("arc", ends, centre, ccw),
%   Array("spline", points); an arc whose ends coincide is Array("circle", u, v, r) and has
%   to be the only edge. Lengths in mm. Error gbd:cad:vbsPath for such an arc in a longer path
%   and for an unknown edge.

if isfield(path, 'edges')
    row = cell(1, numel(path.edges));
    for k = 1:numel(row)
        e = path.edges(k);
        last = e.i1;
        if last < e.i0
            last = last + size(path.points, 1);        % the last edge ends in row 1
        end
        xy = path.points(mod((e.i0:last) - 1, size(path.points, 1)) + 1, :);
        switch e.type
            case 'arc'                                 % about the origin, less than half a turn
                xy = xy([1 end], :);
                row{k} = arc(xy, [0 0], xy(1, 1) * xy(2, 2) - xy(2, 1) * xy(1, 2) > 0);
            case 'line'
                row{k} = edge('line', xy([1 end], :));
            otherwise
                row{k} = edge(e.type, xy);
        end
    end
else
    row = cell(1, numel(path));
    for k = 1:numel(row)
        e = path(k);
        if strcmp(e.type, 'line')
            row{k} = edge('line', e.p);
        elseif strcmp(e.type, 'arc') && max(abs(diff(e.p))) > 1e-9 * max(1, max(abs(e.p(:))))
            row{k} = arc(e.p, e.c, e.ccw);
        elseif strcmp(e.type, 'arc') && isscalar(path)
            row{k} = sprintf('Array("circle"%s)', numbers([e.c, norm(e.p(1, :) - e.c)]));
        else
            error('gbd:cad:vbsPath', 'Edge %d of a path (%s) cannot be drawn.', k, char(e.type));
        end
    end
end
s = sprintf('Array( _\n    %s)', strjoin(row, sprintf(', _\n    ')));
end

function s = edge(type, xy)
s = sprintf('Array("%s"%s)', type, numbers(xy.'));
end

function s = arc(xy, c, ccw)
word = {'False', 'True'};
s = sprintf('Array("arc"%s, %s)', numbers([reshape(xy.', 1, []), c]), word{1 + logical(ccw)});
end

function s = numbers(x)
% ', ' before each number of x.
s = cellfun(@(v) [', ' gbd.cad.vbs.num(v)], num2cell(x(:).'), 'UniformOutput', false);
s = [s{:}];
end
