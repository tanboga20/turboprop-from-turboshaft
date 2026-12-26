function [M, msg, made] = transform(M, op, a)
%TRANSFORM Move, copy, turn, mirror or scale entities.
%   [M, msg, made] = gbd.sketch.geom.transform(M, op, a), M a drawing (gbd.sketch.empty),
%   a.ids the entities and
%     'move'    a.by      [dx dy] mm
%     'copy'    a.by      one shift [dx dy] per copy, one to a row
%     'rotate'  a.centre  [x y], a.angle [deg] anticlockwise, a.copy (false)
%     'mirror'  a.axis    two points [x y; x y] of the axis, a.copy (true)
%     'scale'   a.centre  [x y], a.factor above 0, a.copy (false)
%   With a.copy true the entities stay and made are the ids of the new ones, copy by copy.
%   A dimension changed without the entity it measures keeps its measured points there and
%   only its line and text go along; a copy of it measures the copy of the entity, or
%   nothing when that is not copied. msg (gbd.sketch.refusal) says why nothing was done.

made = zeros(1, 0);
if ~isfield(a, 'ids')
    a.ids = [];
end
[k, msg] = gbd.sketch.geom.editable(M, a.ids);
if ~isempty(msg)
    return
end
no = @gbd.sketch.refusal;
copies = numberOf(a, 'copy', strcmp(op, 'mirror')) ~= 0;
move = @(varargin) gbd.sketch.geom.similarity(varargin{:});
switch op
    case {'move', 'copy'}
        by = pointsOf(a, 'by', 1);
        copies = strcmp(op, 'copy');
        if isempty(by) || (~copies && size(by, 1) > 1)
            msg = no('number');
            return
        end
        A = move('move', by(1, :));
        for j = 2:size(by, 1)
            A(j) = move('move', by(j, :));
        end
    case 'rotate'
        centre = pointsOf(a, 'centre', 1);
        angle = numberOf(a, 'angle', NaN);
        if size(centre, 1) ~= 1 || isnan(angle)
            msg = no('number');
            return
        end
        A = move('rotate', centre, angle);
    case 'scale'
        centre = pointsOf(a, 'centre', 1);
        factor = numberOf(a, 'factor', NaN);
        if size(centre, 1) ~= 1
            msg = no('number');
            return
        elseif ~(factor > 0)
            msg = no('factor');
            return
        end
        A = move('scale', centre, factor);
    case 'mirror'
        axis = pointsOf(a, 'axis', 2);
        if size(axis, 1) ~= 2
            msg = no('number');
            return
        elseif norm(axis(2, :) - axis(1, :)) <= 1e-9
            msg = no('axis');
            return
        end
        A = move('mirror', axis(1, :), axis(2, :));
end

old = M.entities(k);
ids = [old.id];
N = M;
for j = 1:numel(A)
    E = old;
    for i = 1:numel(E)
        e = gbd.sketch.geom.mapped(old(i), A(j));
        if strcmp(e.type, 'dim')
            e = linked(e, old(i), ids, copies);
        end
        [E(i), msg] = gbd.sketch.geom.checked(e);
        if ~isempty(msg)
            return
        end
    end
    if copies
        [E, N] = renumbered(E, ids, N);
        made = [made, E.id]; %#ok<AGROW>
        N.entities = [N.entities, E];
    else
        N.entities(k) = E;
    end
end
M = N;
end

function e = linked(e, before, ids, copies)
% A dimension after the change: its links to entities outside it are cut in a copy, else
% the points they give stay where they are.
out = e.geom.ref(:, 1) ~= 0 & ~ismember(e.geom.ref(:, 1), ids);
if copies
    e.geom.ref(out, :) = 0;
    if any(out)
        e.props.driving = false;
        e.props.target = NaN;
    end
elseif any(out)
    if ~strcmp(e.props.kind, 'linear') && ~strcmp(e.props.kind, 'aligned')
        out(:) = true;
    end
    e.geom.p(out, :) = before.geom.p(out, :);
    e.geom.dir = before.geom.dir;
end
end

function [E, N] = renumbered(E, ids, N)
% New ids for copies, in the links between them too.
new = N.next + (0:numel(E) - 1);
N.next = N.next + numel(E);
for i = 1:numel(E)
    E(i).id = new(i);
    if strcmp(E(i).type, 'dim')
        [in, at] = ismember(E(i).geom.ref(:, 1), ids);
        E(i).geom.ref(in, 1) = new(at(in));
    elseif strcmp(E(i).type, 'hatch')               % the copy lies between the copies
        [in, at] = ismember(E(i).geom.from, ids);
        E(i).geom.from(in) = new(at(in));
    end
end
end
