function p = place(p, t, phase)
%PLACE The instances of a part in the assembly.
%   p = gbd.cad.plan.place(p, t)          at the rows [x y z] of t [mm]
%   p = gbd.cad.plan.place(p, t, phase)   each turned about its Z axis by phase [deg], one
%                                         number for all or one for each row
%   Fills p.instances and p.qty. The name is <id>.<k>, R the turn by phase, explode [0 0 0].

if nargin < 3
    phase = 0;
end
n = size(t, 1);
phase = phase(:) .* ones(n, 1);
for k = 1:n
    a = phase(k);
    R = [cosd(a), -sind(a), 0; sind(a), cosd(a), 0; 0, 0, 1];
    p.instances(k) = struct('name', sprintf('%s.%d', p.id, k), 'R', R, 't', t(k, :), ...
        'explode', [0 0 0], 'phase', a);
end
p.qty = n;
end
