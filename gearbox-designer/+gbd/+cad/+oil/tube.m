function p = tube(id, route, bore, D, what)
%TUBE A bent tube of the oil system: straight pieces joined by elbows.
%   p = gbd.cad.oil.tube(id, route, bore, D)
%   p = gbd.cad.oil.tube(id, route, bore, D, what), a part of gbd.cad.newPart with its one
%   instance in place. Lengths in mm: route rows [x y z], its corners in the frame of the
%   assembly, bore and D the inner and the outer diameter; what {tr, en} joins the names.
%
%   Frame of the part: z = 0 the first end, Z along the first piece. Every corner is an elbow
%   of the radius tube_bend D along its middle line, smaller where the pieces beside it are
%   too short for it. An elbow of the angle a and the radius r takes r tan(a/2) of both pieces
%   and is r a long.
%   Volume in closed form: pi/4 (D² - bore²) times the length of the middle line, since the
%   section stands square to it and has its centre on it (Pappus); this holds for r >= D/2.
%   A corner with less room is a mitre, r = 0, for which it holds as well.
%   Surfaces: end_a, end_b (tube_end). Finding tube_bend where an elbow comes below r = D.
%   Error gbd:cad:oil:tube for a route without a length or a tube without a wall.

route = route([true; vecnorm(diff(route), 2, 2) > 1e-6], :);
v = diff(route);
L = vecnorm(v, 2, 2);
if isempty(L) || ~(D > bore && bore > 0)
    error('gbd:cad:oil:tube', 'The tube %s has no length or no wall.', char(id));
end
u = v ./ L;
n = numel(L);
turn = acos(min(max(sum(u(1:n - 1, :) .* u(2:n, :), 2), -1), 1));
r0 = gbd.cad.oil.size('tube_bend') * D;
take = [0; r0 * tan(turn / 2); 0];                       % of the pieces beside each corner
for k = 1:n
    over = (take(k) + take(k + 1)) / (0.98 * L(k));
    if over > 1
        take([k, k + 1]) = take([k, k + 1]) / over;
    end
end
r = zeros(n - 1, 1);
on = turn > 1e-6;
r(on) = take([false; on; false]) ./ tan(turn(on) / 2);
r(r < D / 2) = 0;                                        % cut to a mitre and welded
developed = sum(L) - 2 * sum(r .* tan(turn / 2)) + sum(r .* turn);

p = oilPart(id, 'tube', 'stainless', 'cad_part_oil_tube');
if nargin > 4 && ~isempty(what)
    p.name_tr = sprintf('%s: %s', p.name_tr, what{1});
    p.name_en = sprintf('%s: %s', p.name_en, what{2});
end
R = frameOf(u(1, :));
own = (route - route(1, :)) * R;
% the last end lies on no axis of the part, so its place is a surface of its own
p = made(p, {'bore', bore, 'mm', 'calc:gbd.cad.oil.routes'; 'D', D, 'mm', 'rule:tube_wall'; ...
    'length', developed, 'mm', 'layout'; 'n_bends', nnz(on), '–', 'layout'; ...
    'bend_r', min([r(on); r0]), 'mm', 'rule:tube_bend'}, ...
    {'end_a', 'tube_end', D, 0, 0, [0 0]; 'end_b', 'tube_end', D, own(end, 3), own(end, 3), own(end, 1:2)}, ...
    {'Tube', 'Rib', struct('path', own, 'r', r, 'd', D); 'Bore', 'Slot', struct('path', own, 'r', r, 'd', bore)}, ...
    pi / 4 * (D^2 - bore^2) * developed);
p.instances = struct('name', [p.id '.1'], 'R', R, 't', route(1, :), 'explode', [0 0 0], 'phase', 0);
if any(r(on) < D)
    p.findings(end + 1) = gbd.cad.oil.finding('tube_bend', {p.name_tr, p.name_en}, min(r(on)), D);
end
end
