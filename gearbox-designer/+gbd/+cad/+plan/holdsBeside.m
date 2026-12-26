function varargout = holdsBeside(varargin)
%HOLDSBESIDE The retaining rings of shafts that lie close beside each other.
%   [b1, b2, ...] = gbd.cad.plan.holdsBeside(xy1, b1, xy2, b2, ...)
%
%   Each xy has the places of a shaft in rows [x y] and b its bearings (gbd.cad.plan.bearingRow).
%   A ring stands beyond its liner on all sides, and so does the pad of the housing under it. Two
%   round ones may meet between shafts that are close. Then both get a straight edge there.
%
%   The metal between the two liners is shared evenly. With the centre distance a, the
%   radii R1 and R2 of the liners and the running clearance c each edge lies
%     g = (a - R1 - R2 - c)/2
%   beyond its liner. g has to be at least the wall of the housing. Otherwise the
%   rings stay round and meet, and gbd.cad.partPlan says so (retainers_meet).
%   The pad whose face stands further out gets the same edge, down to the face of the other.
%   Ring and screws are then worked out again with the edges (gbd.cad.plan.linerHold). A
%   shaft with several places has one ring for all, so it carries the edges of all of them.

[xy, rows] = deal(varargin(1:2:end), varargin(2:2:end));
[c, w] = deal(gbd.cad.rule('running_clearance'), gbd.cad.rule('housing_wall'));
n = numel(rows);
held = cell(1, n);
flats = repmat({zeros(0, 3)}, 1, n);
for i = 1:n
    held{i} = holdOf(rows{i});
end
for i = find(~cellfun(@isempty, held))
    for j = find(~cellfun(@isempty, held))
        [h, o] = deal(held{i}, held{j});
        ahead = h.side * (faceOf(h) - faceOf(o));          % how far the own face stands out before the other
        if h.side ~= o.side
            continue
        end
        for p = xy{i}.'
            for q = xy{j}.'
                a = norm(p - q);
                if i == j && a < 1e-6
                    continue
                end
                meet = [h.ring.D_o + o.ring.D_o, (ahead > 0) * (h.pad.D + o.ring.D_o), (ahead < 0) * (h.ring.D_o + o.pad.D)];
                g = (a - (h.D_out + o.D_out) / 2 - c) / 2;
                if a < max(meet) / 2 + c - 1e-9 && g >= w - 1e-9
                    beta = atan2d(q(2) - p(2), q(1) - p(1));
                    flats{i}(end + 1, :) = [beta, h.D_out / 2 + g, max(ahead, 0)];
                end
            end
        end
    end
end
for i = find(~cellfun(@isempty, flats))
    rows{i} = again(rows{i}, held{i}, merged(flats{i}));
end
varargout = rows;
end

function h = holdOf(b)
h = [];
if ~isempty(b(1).seat)
    seats = [b.seat];
    h = [seats.hold];
    if ~isempty(h)
        h = h(1);
    end
end
end

function z = faceOf(h)
% The face of the housing the ring lies on.
z = h.ring.z(1 + (h.side < 0));
end

function F = merged(F)
% One edge for each direction, the closest to the axis and the deepest.
[~, ~, k] = uniquetol(mod(F(:, 1) + 1e-6, 360), 1e-5, 'DataScale', 1);
F = cell2mat(arrayfun(@(i) [F(find(k == i, 1), 1), min(F(k == i, 2)), max(F(k == i, 3))], (1:max(k)).', 'UniformOutput', false));
end

function b = again(b, h, F)
seats = [b.seat];
on = arrayfun(@(s) ~isempty(s.hold), seats);
in = b(on);
in = [in(strcmp({in.kind}, 'qj')), in(~strcmp({in.kind}, 'qj'))];
new = gbd.cad.plan.linerHold(in, h.D_out, h.side, h.load, F, h.cast);
for k = find(on)
    b(k).seat.hold = gbd.cad.plan.linerHold(new, b(k).seat);
end
end
