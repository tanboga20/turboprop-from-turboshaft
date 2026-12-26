function C = clearances(Y, P)
%CLEARANCES The least distance of every tube and jet to the parts that turn beside it.
%   C = gbd.cad.oil.clearances(Y, P): Y of gbd.cad.oil.system, P the part plan. A struct array,
%   one element per branch and kind of piece:
%     branch     id of the branch
%     piece      'tube' (outside and inside), 'jet'
%     gap_mm     free distance to the nearest turning part, Inf without one
%     part       its id
%     need_mm    the distance it has to keep: running_clearance; 0 for a jet at the outer ring
%                of a bearing, which ends at the part it feeds. Jets drilled into a pin or a
%                liner are no pieces of their own
%   Closed form: a turning part is the cylinder its tips sweep, a tube and a jet are straight
%   round pieces with flat ends, those at a slant with round ones. Jets on a carrier turn with it: for them the planets stand still
%   and only the sun turns.

V = bodies(P);
c = gbd.cad.rule('running_clearance');
C = struct('branch', {}, 'piece', {}, 'gap_mm', {}, 'part', {}, 'need_mm', {});
for b = Y.branches
    [S, names] = deal(V.turning, V.part);
    if b.rotating
        [S, names] = beside(P, b);
    end
    bars = zeros(0, 7);
    if ~b.rotating
        bars = [pieces(b.route, b.tube_mm / 2); pieces(b.inner, b.tube_mm / 2)];
    else
        [T, n] = deal(V.turning, V.part);
        C(end + 1) = least(b.id, 'tube', [pieces(b.route, b.tube_mm / 2); pieces(b.inner, b.tube_mm / 2)], T, n, c); %#ok<AGROW>
    end
    if ~isempty(bars)
        C(end + 1) = least(b.id, 'tube', bars, S, names, c); %#ok<AGROW>
    end
    jets = b.jets([b.jets.nozzle]);
    bars = zeros(0, 7);
    for j = jets
        bars(end + 1, :) = [j.at - j.L_mm * j.aim, j.at, j.D_mm / 2]; %#ok<AGROW>
    end
    if isempty(bars)
        continue
    end
    need = c;
    if ~b.rotating && startsWith(b.id, 'ring_')
        need = 0;
    end
    C(end + 1) = least(b.id, 'jet', bars, S, names, need); %#ok<AGROW>
end
end

function r = least(id, piece, bars, S, names, need)
r = struct('branch', id, 'piece', piece, 'gap_mm', Inf, 'part', '', 'need_mm', need);
for q = bars.'
    [g, k] = min(flat(q, S));
    if g < r.gap_mm
        [r.gap_mm, r.part] = deal(g, names{k});
    end
end
end

function g = flat(q, S)
% The distance of a straight round piece with flat ends to each cylinder of S. Seen along the
% axis of the gearbox a piece across it is a rectangle and one along it a disc. The larger
% of the two gaps, across and along the axis, is never more than the true distance.
a = q(1:3).';
b = q(4:6).';
r = q(7);
v = b(1:2) - a(1:2);
if norm(v) < 1e-9
    across = hypot(S(:, 1) - a(1), S(:, 2) - a(2)) - r - S(:, 5);
    z = sort([a(3), b(3)]);
else
    u = v / norm(v);
    along = min(max((S(:, 1:2) - a(1:2)) * u.', 0), norm(v));
    side = (S(:, 1:2) - a(1:2)) * [-u(2); u(1)];
    side = min(max(side, -r), r);
    x = a(1:2) + along * u + side * [-u(2), u(1)];         % the point of the rectangle nearest by
    across = hypot(S(:, 1) - x(:, 1), S(:, 2) - x(:, 2)) - S(:, 5);
    z = [min(a(3), b(3)) - r, max(a(3), b(3)) + r];
end
beside = max(S(:, 3) - z(2), z(1) - S(:, 4));
g = max(across, beside);
on = across > 0 & beside > 0;
g(on) = hypot(across(on), beside(on));
if norm(v) > 1e-9 && abs(a(3) - b(3)) > 1e-9               % the box round a slanted piece is too large
    g = max(g, bodyGap(a, b, r, S));
end
end

function Q = pieces(path, r)
Q = zeros(0, 7);
if size(path, 1) > 1
    Q = [path(1:end - 1, :), path(2:end, :), repmat(r, size(path, 1) - 1, 1)];
end
end

function [S, names] = beside(P, b)
% The sun and the planets of the stage of a carrier as cylinders where they stand.
tag = regexprep(b.id, '^carrier', '');
S = zeros(0, 5);
names = {};
for id = {'sun', 'planet'}
    p = P.parts(strcmp({P.parts.id}, [id{1} tag]));
    teeth = p.surfaces(strcmp({p.surfaces.type}, 'gear_teeth'));
    for q = p.instances
        S(end + 1, :) = [q.t(1:2), q.t(3) + [teeth.z0, teeth.z1], p.gear.da / 2]; %#ok<AGROW>
        names{end + 1} = p.id; %#ok<AGROW>
    end
end
end
