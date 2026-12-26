function R = ribs(h)
%RIBS The gussets that tie the noses of the housing to the walls they stand on.
%   R = gbd.cad.plan.ribs(h): h what gbd.cad.plan.housingParts takes, with h.ribs, a struct
%   with n (gussets round each nose), t (their thickness) and L (how far they reach along the
%   nose) [mm]; [] or n = 0 for none.
%
%   A nose is a long tube that carries the propeller at its end. It stands on a thin flat
%   wall, which bends like the skin of a drum. The gussets are triangular plates between the
%   two: at the wall they reach out to the shell of the housing, at their tip they run out on
%   the nose. They stand evenly round it, the first one towards +y, so that the housing keeps
%   its plane of symmetry. One that would run into the boss or the hole of another shaft ends
%   before it; one with less than half its thickness of height left is not made.
%   R is a struct array with part ('rear' or 'front') and the args of a gusset
%   (gbd.cad.part.gussetAt), 1x0 for none.

R = struct('part', {}, 'args', {});
if ~isfield(h, 'ribs') || isempty(h.ribs) || ~(h.ribs.n > 0)
    return
end
w = thickOf(h);
c = gbd.cad.rule('running_clearance');
own = find(isnan(h.zones(:, 3)));
outline = gbd.cad.hullOutline(h.circles);
for side = [-1 1]
    k = own + side;
    if k < 1 || k > size(h.zones, 1)
        continue
    end
    [name, z0, z1, foot] = deal('front', h.zones(k, 1), h.zones(k, 2), w.front);
    if side < 0
        [name, z0, z1, foot] = deal('rear', h.zones(k, 2), h.zones(k, 1), w.rear);
    end
    nose = h.zones(k, 3) / 2;
    tip = z0 + side * min(h.ribs.L, abs(z1 - z0));
    near = h.walls(strcmp({h.walls.part}, name));
    others = zeros(0, 3);                                  % holes beside the nose that open at its foot,
                                                           % and the solid for the screws of their rings
    for q = near
        s = [q.seats(:, [1 2 3 5]), q.seats(:, 5) + q.seats(:, 4)];
        s = s(abs(q.z - z0) <= foot | min(abs(s(:, 4:5) - z0), [], 2) < 1e-6, 1:3);
        p = q.passes(repmat(abs(q.z - z0) <= foot, size(q.passes, 1), 1), :);
        others = [others; s; p]; %#ok<AGROW>
        if isfield(q, 'holds')
            for o = reshape(q.holds, 1, [])
                if min(o.pad.z) < max(z0, tip) && max(o.pad.z) > min(z0, tip)
                    others(end + 1, :) = [o.xy, o.pad.D - 2 * w.hub]; %#ok<AGROW>
                end
            end
        end
    end
    others = others(hypot(others(:, 1), others(:, 2)) > nose, :);
    for a = 90 + 360 / h.ribs.n * (0:h.ribs.n - 1)
        u = [cosd(a), sind(a)];
        r = min(arrayfun(@(off) reach(outline, u, off), [-1 0 1] * h.ribs.t / 2)) - w.shell / 2;
        for o = others.'
            along = u * o(1:2);
            off = abs(u * [0 1; -1 0] * o(1:2));
            room = o(3) / 2 + w.hub + c + h.ribs.t / 2;
            if along > 0 && off < room
                r = min(r, along - sqrt(room^2 - off^2));
            end
        end
        if r < nose + h.ribs.t / 2
            continue
        end
        R(end + 1) = struct('part', name, 'args', struct('outline', [], 'circles', zeros(0, 3), ...
            'angle', a, 't', h.ribs.t, 'r', [nose - w.nose / 2, r, nose], 'z', [z0, tip], ...
            'z0', min(z0, tip), 'z1', max(z0, tip))); %#ok<AGROW>
    end
end
end

function t = thickOf(h)
% The thicknesses of the zones: h.thick, or the one wall h.wall.
x = [];
if isfield(h, 'thick') && ~isempty(h.thick)
    x = h.thick;
elseif isfield(h, 'wall')
    x = h.wall;
end
t = gbd.cad.plan.thickness(x);
end

function r = reach(seg, u, off)
% How far the outline lies ahead in the direction u from a point beside the axis by off.
r = 0;
from = off * [-u(2), u(1)];
for s = seg
    if strcmp(s.type, 'line')
        v = diff(s.p);
        if abs(u(1) * v(2) - u(2) * v(1)) < 1e-9 * norm(v)
            continue                                       % it runs alongside
        end
        x = [u.', -v.'] \ (s.p(1, :) - from).';
        if x(1) > 0 && x(2) >= -1e-9 && x(2) <= 1 + 1e-9
            r = max(r, x(1));
        end
        continue
    end
    R = norm(s.p(1, :) - s.c);
    o = reshape(s.c, 1, 2) - from;
    b = u * o.';
    D = b^2 - o * o.' + R^2;
    if D < 0
        continue
    end
    x = b + sqrt(D);
    p = x * u - o;
    v = s.p - s.c;
    turn = mod(atan2(v(2, 2), v(2, 1)) - atan2(v(1, 2), v(1, 1)), 2 * pi);
    at = mod(atan2(p(2), p(1)) - atan2(v(1, 2), v(1, 1)), 2 * pi);
    if isscalar(seg) || at <= turn + 1e-9 || at > 2 * pi - 1e-9
        r = max(r, x);
    end
end
end
