function S = cadSection(p, z)
%CADSECTION The cross-section of a planned part: its features carried out one after the other.
%   S = cadSection(p, z) is the polyshape of the part p (gbd.cad.newPart) at the height z
%   [mm] of its own frame, built from p.features alone, in their order, as a CAD system
%   would build it. z must not lie on the face of a feature. Circles are polygons with
%   corners at whole degrees, so that two circles of one centre and diameter are the same
%   polygon; tooth spaces are the planned cutters, turned by the helix.
%
%   Shared helper of the tests (not a test itself).

S = polyshape();
tool = polyshape();
made = struct();                            % the shape of each feature, for its pattern
for f = p.features
    a = f.args;
    shape = polyshape();
    switch f.type
        case 'Shaft'
            shape = discs(crossings(a.profile, z));
            S = union(S, shape);
        case 'Pad'
            if z > a.z0 && z < a.z1
                shape = area2(a, z);
                S = union(S, shape);
            end
        case 'Fillet'                                      % the width a post has at this height
            t = zeros(0, 1);
            for e = a.sketch
                if (e.p(1, 2) - z) * (e.p(2, 2) - z) < 0
                    if strcmp(e.type, 'arc')               % the side of the circle its ends lie on
                        R = norm(e.p(1, :) - e.c);
                        t(end + 1) = e.c(1) + sign(sum(e.p(:, 1)) - 2 * e.c(1)) * sqrt(R^2 - (z - e.c(2))^2); %#ok<AGROW>
                    else
                        t(end + 1) = interp1(e.p(:, 2), e.p(:, 1), z); %#ok<AGROW>
                    end
                end
            end
            if ~isempty(t)
                t = [min(t), max(t)];
                shape = rotate(polyshape([a.r0 a.r1 a.r1 a.r0], t([1 1 2 2])), a.angle_deg);
                S = union(S, shape);
            end
        case 'Pocket'
            if z > a.z0 && z < a.z1
                shape = area2(a);
                S = subtract(S, shape);
            end
        case 'CloseSurface'
            if z > a.z0 && z < a.z1
                turn = 360 * (z - a.z0) / a.lead * (1 - 2 * strcmp(a.hand, 'left'));
                shape = rotate(polyshape(a.points), turn);
                tool = shape;
            end
        case 'CircPattern'
            base = made.(a.of);
            if base.NumRegions > 0
                if isfield(a, 'step')
                    step = a.step;
                else
                    step = a.step_deg;
                end
                all = repmat(base, 1, f.count - 1);
                for k = 1:f.count - 1
                    all(k) = rotate(base, k * step);
                end
                all = union(all);
                kind = p.features(strcmp({p.features.name}, a.of)).type;
                if strcmp(f.body, 'Tool')
                    tool = union(tool, all);
                elseif any(strcmp(kind, {'Pad', 'Fillet'}))
                    S = union(S, all);
                else
                    S = subtract(S, all);
                end
            end
        case 'Remove'
            S = subtract(S, tool);
        case 'Drill'                                       % a hole along a radius
            v = a.to - a.from;
            assert(abs(v(3)) < 1e-9, 'cadSection:type', 'A hole at a slant has no section here.');
            if abs(z - a.from(3)) < a.d / 2
                h = sqrt(a.d^2 / 4 - (z - a.from(3))^2) * [-v(2), v(1)] / norm(v);
                shape = polyshape([a.from(1:2) - h; a.to(1:2) - h; a.to(1:2) + h; a.from(1:2) + h]);
                S = subtract(S, shape);
            end
        otherwise
            error('cadSection:type', 'Unknown type of feature: %s.', f.type);
    end
    made.(f.name) = shape;
end
end

function s = area2(a, z)
% The shape of a pad or pocket: a cutter, a gusset at the height z, an outline or circles.
if isfield(a, 'angle')
    s = polyshape(outline(gbd.cad.part.gussetAt(a, z)));
elseif isfield(a, 'points')
    s = polyshape(a.points);
elseif isfield(a, 'outline') && ~isempty(a.outline)
    s = polyshape(outline(a.outline));
else
    s = polyshape();
    for q = a.circles.'
        s = union(s, translate(disc(q(3) / 2), q(1), q(2)));
    end
end
end

function s = disc(r)
t = (0:359).';
s = polyshape(r * [cosd(t), sind(t)], 'Simplify', false);
end

function s = discs(r)
% The rings between the radii r, taken in pairs.
s = polyshape();
for k = 1:2:numel(r)
    ring = disc(r(k + 1));
    if r(k) > 0
        ring = subtract(ring, disc(r(k)));
    end
    s = union(s, ring);
end
end

function r = crossings(seg, z)
% The radii at which a closed profile crosses the height z, rising.
r = zeros(1, 0);
for e = seg
    if min(e.p(:, 2)) < z && max(e.p(:, 2)) > z
        if strcmp(e.type, 'line')
            r(end + 1) = e.p(1, 1) + (z - e.p(1, 2)) / diff(e.p(:, 2)) * diff(e.p(:, 1)); %#ok<AGROW>
        else
            R = hypot(e.p(1, 1) - e.c(1), e.p(1, 2) - e.c(2));
            side = sign(mean(e.p(:, 1)) - e.c(1));
            r(end + 1) = e.c(1) + side * sqrt(R^2 - (z - e.c(2))^2); %#ok<AGROW>
        end
    end
end
r = sort(r);
end

function xy = outline(seg)
% Points on a path of lines and arcs, those of an arc at whole degrees.
xy = zeros(0, 2);
for e = seg
    xy(end + 1, :) = e.p(1, :); %#ok<AGROW>
    if strcmp(e.type, 'arc')
        v = e.p - e.c;
        t = atan2d(v(:, 2), v(:, 1));
        turn = mod(diff(t), 360);
        turn = turn + 360 * (turn < 1e-9);
        t = (floor(t(1)) + 1:ceil(t(1) + turn) - 1).';
        xy = [xy; e.c + hypot(v(1, 1), v(1, 2)) * [cosd(t), sind(t)]]; %#ok<AGROW>
    end
end
end
