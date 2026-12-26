function rows = pathRows(name, path, axes)
%PATHROWS A closed path as rows of the table of a part script (gbd.cad.vbs.partScript).
%   rows = gbd.cad.vbs.pathRows(name, seg, axes)     a path of gbd.cad.profileArea: the profile
%                                      (r, z) of a revolved body or an outline [x y]
%   rows = gbd.cad.vbs.pathRows(name, tool, axes)    tool.points and tool.edges, the cutter of a
%                                      tooth space (tool and toolEdges of gbd.cad.toothSpace)
%     name   the feature the path belongs to
%     axes   the two columns of its coordinates: 'xy', 'xz' for a profile (r, z), 'yz' for an
%            outline across a radius
%
%   Columns: feature, number of the edge, kind, start (x y z), end (x y z), centre (x y z) and
%   radius. One row for an edge: 'line', 'arc ccw' or 'arc cw', which runs anticlockwise or
%   clockwise about its centre as seen in the plane of the two columns. A 'spline' has a row
%   from each of its points to the next one, all with the number of the edge. An arc whose ends
%   coincide is a 'circle' with its centre and radius and has to be the only edge. Lengths in mm.
%   Error gbd:cad:vbsPath for such an arc in a longer path and for an unknown edge.

at = double(axes) - double('x') + 1;
rows = cell(0, 13);
if isfield(path, 'edges')
    n = size(path.points, 1);
    for k = 1:numel(path.edges)
        e = path.edges(k);
        last = e.i1;
        if last < e.i0
            last = last + n;                           % the last edge ends in row 1
        end
        xy = path.points(mod((e.i0:last) - 1, n) + 1, :);
        switch e.type
            case 'arc'                                 % about the origin, less than half a turn
                arc(k, xy([1 end], :), [0 0], xy(1, 1) * xy(end, 2) - xy(end, 1) * xy(1, 2) > 0);
            case 'line'
                edge(k, 'line', xy([1 end], :));
            otherwise
                edge(k, e.type, xy);
        end
    end
else
    for k = 1:numel(path)
        e = path(k);
        if strcmp(e.type, 'line')
            edge(k, 'line', e.p);
        elseif strcmp(e.type, 'arc') && max(abs(diff(e.p))) > 1e-9 * max(1, max(abs(e.p(:))))
            arc(k, e.p, e.c, e.ccw);
        elseif strcmp(e.type, 'arc') && isscalar(path)
            row = {name, k, 'circle', [], [], [], [], [], [], [], [], [], norm(e.p(1, :) - e.c)};
            row(9 + at) = num2cell(e.c);
            rows(end + 1, :) = row; %#ok<AGROW>
        else
            error('gbd:cad:vbsPath', 'Edge %d of a path (%s) cannot be drawn.', k, char(e.type));
        end
    end
end

    function edge(number, kind, xy)
        for j = 1:size(xy, 1) - 1
            line = {name, number, kind, [], [], [], [], [], [], [], [], [], []};
            line([3 + at, 6 + at]) = num2cell([xy(j, :), xy(j + 1, :)]);
            rows(end + 1, :) = line;
        end
    end

    function arc(number, xy, c, ccw)
        word = {'arc cw', 'arc ccw'};
        edge(number, word{1 + logical(ccw)}, xy);
        rows(end, 9 + at) = num2cell(c);
    end
end
