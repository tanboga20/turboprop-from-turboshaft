function [S, why] = transfer(D, V, Q)
%TRANSFER How the oil gets from the housing into a turning planet carrier.
%   [S, why] = transfer(D, V, Q): D the sizes of the carrier (data of gbd.cad.oil.jets), V
%   the room of the parts (bodies), Q the flow of the carrier [L/min]. Lengths in mm in the
%   frame of the assembly; the carrier turns about the z axis through [0 0]. S is [] where
%   neither way has room, and why names the shorter one ('sleeve').
%
%   A sleeve that stands still passes the oil through an annular groove into drillings of the
%   carrier. Piston rings on both sides of the groove seal it (not modelled). Two places:
%     'bore'  inside the bore of plate A, bolted to the wall behind the carrier. The oil then
%             flows outwards on its whole way, which the turning helps
%     'hub'   round the hub of plate B, bolted to the wall ahead of the carrier. Taken where
%             a bearing or another part fills the room behind plate A
%   Fields of S:
%     type, wall (row of V.walls), z_wall the face of the wall it sits on
%     profile     rows [r z] of its section, z_groove, w_groove, r_groove [bottom, open side]
%     r_axial, d_axial   the drilling along the axis that leads from the wall to the groove
%     r_feed      radius at which the oil enters the carrier
%     d_drill     bore of the drillings in the carrier
%     way         rows [r z]: the way in the carrier from the groove to its plate; the last z
%                 is the plane of the plate in which the drillings run outwards
%     side        1 when the wall lies ahead of the carrier, -1 behind it

LIP = 1.5;                                 % thinnest edge of steel beside a groove, mm
FAR = 40;                                  % a longer sleeve would stand too freely, mm (app assumption)
size_ = @(id) gbd.cad.oil.size(id);
c = gbd.cad.rule('running_clearance');
[land, groove, gap] = deal(size_('steel_land'), size_('groove_depth'), size_('sleeve_gap'));
S = [];
why = 'sleeve';
xy = vertcat(V.shell.p);
far = max(hypot(xy(:, 1), xy(:, 2)));                      % the drilling in the wall may be as long
bore = max([size_('drill_min'), sqrt(4 * Q / 6e4 / (pi * size_('v_line'))) * 1e3, far / size_('drill_ratio')]);
bore = ceil(bore / 0.5 - 1e-9) * 0.5;
drill = min(size_('drill_min'), floor((D.tc - 2 * land) / 0.5) * 0.5);
if drill < 2
    return
end

% ---- inside the bore of plate A
k = find([V.walls.z1] <= D.z + 1e-6, 1, 'last');
between = false;
if ~isempty(k)                                             % the wall is not right behind the carrier
    between = D.z - V.walls(k).z1 > FAR || any(V.turning(:, 3) < D.z - 1e-6 & V.turning(:, 4) > V.walls(k).z1 + 1e-6 ...
        & V.turning(:, 5) >= D.r_bore - gap);
end
if ~isempty(k) && ~between && ~any(onAxis(V, k))
    face = V.walls(k).z1;
    foot = min(5, D.z - face - c);
    last = min(D.z + D.tc, D.zP - c);
    inside = V.turning(:, 3) < last + c - 1e-6 & V.turning(:, 4) > face - c & hypot(V.turning(:, 1), V.turning(:, 2)) < 1e-6 ...
        & V.turning(:, 5) < D.r_bore - gap;
    shaft = max([0; V.turning(inside, 5)]);
    r = D.r_bore - gap;
    d = min(bore, floor((r - groove - 2 * land - shaft - c) / 0.5) * 0.5);
    while drill >= 2 && foot >= 3 && d >= 3
        w = drill + 1;
        z = min(D.z + D.tc / 2, last - LIP - w / 2);
        if z - drill / 2 - LIP >= D.z
            axial = r - groove - land - d / 2;
            ri = axial - d / 2 - land;
            S = struct('type', 'bore', 'wall', k, 'z_wall', face, 'profile', ...
                [ri face; r + 10, face; r + 10, face + foot; r, face + foot; r, z - w / 2; r - groove, z - w / 2; ...
                r - groove, z + w / 2; r, z + w / 2; r, last; ri, last], 'z_groove', z, 'w_groove', w, ...
                'r_groove', [r - groove, r], 'r_axial', axial, 'd_axial', d, 'r_feed', D.r_bore, ...
                'd_drill', drill, 'way', [D.r_bore, z], 'side', -1);
            return
        end
        drill = drill - 0.5;                               % a thin plate takes a smaller one
    end
end

% ---- round the hub of plate B
drill = min(size_('drill_min'), floor((D.tc - 2 * land) / 0.5) * 0.5);
zB = D.z + 2 * D.tc + D.gap;
k = find([V.walls.z0] >= zB + D.hub_L - 1e-6, 1);
if isempty(k) || ~(D.hub_L > 0)
    return
end
face = V.walls(k).z0;
seat = V.seats(onAxis(V, k));
last = zB + D.hub_L;
open_ = 0;
if ~isempty(seat)
    last = min(last, min([seat.z0]) - c);
    open_ = max([seat.D]) / 2;
end
first = zB + c;
w = min(drill + 1, last - first - 2 * LIP);
inner = min(D.r_hub, D.a - D.r_pin);                      % thick pins reach in under the hub
drill = min([drill, w - 1, floor((inner - D.r_shaft - 2 * land) / 0.5 + 1e-9) * 0.5]);
if face - zB > FAR || drill < 2
    return
end
w = min(w, drill + 1);
z = (first + last) / 2;
r = D.r_hub + gap;
axial = max(r + groove + land + bore / 2, open_ + V.w + bore / 2);
out = axial + bore / 2 + land + 4;
foot = max(open_ + 1, r);
profile = [r first; out first; out face; foot face];
if foot > r + 1e-6
    profile = [profile; foot last; r last];
end
profile = [profile; r, z + w / 2; r + groove, z + w / 2; r + groove, z - w / 2; r, z - w / 2];
S = struct('type', 'hub', 'wall', k, 'z_wall', face, 'profile', profile, 'z_groove', z, 'w_groove', w, ...
    'r_groove', [r + groove, r], 'r_axial', axial, 'd_axial', bore, 'r_feed', D.r_hub, 'd_drill', drill, ...
    'way', [D.r_hub, z; (D.r_shaft + inner) / 2, z; (D.r_shaft + inner) / 2, zB - D.tc / 2], 'side', 1);
end

function on = onAxis(V, k)
% The seats of the wall k whose bearing stands on the axis of the carrier.
on = arrayfun(@(s) s.wall == k && norm(s.xy) < 1e-6, V.seats);
end
