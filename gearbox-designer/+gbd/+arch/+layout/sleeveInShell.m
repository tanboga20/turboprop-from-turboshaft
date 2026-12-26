function V = sleeveInShell(sleeve, b, D_z, a, r)
%SLEEVEINSHELL What the shell of the housing changes on the sleeve round a ring gear [mm^3].
%   V = gbd.arch.layout.sleeveInShell(sleeve, b, D_z, a, r): sleeve is the outer diameter its own
%   wall asks for and b the width of the ring [mm], D_z the diameter of the housing and a the
%   distance of its second axis [mm], r is gbd.arch.layout.drawnRules. A sleeve near the shell is
%   joined to it (gbd.cad.plan.sleeveOf): the slot between them is metal. What lies in the shell
%   already is not counted twice. The outline is a circle, or two of them with their tangents:
%   then the sleeve meets half of the shell about its own axis and the two flat sides.

w = r.housing_wall;
long = b + r.ring_snap_t + 3 * r.ring_snap_depth;              % beside the wall that holds it
D = gbd.cad.plan.sleeveOf(sleeve, D_z - 2 * w, w, r.cast_slot_min);
[R, hull] = deal(D / 2, D_z / 2);
in = hull - w;
inShell = pi * max(min(R, hull).^2 - in.^2, 0);
belt = inShell / 2 + beyond(R, in) - beyond(R, hull);
inShell = (a > 0) .* belt + ~(a > 0) .* inShell;
V = (pi / 4 * (D.^2 - sleeve.^2) - inShell) .* long;
end

function A = beyond(R, h)
% The part of a circle of the radius R beyond a line at the distance h from its middle.
h = min(h, R);
A = R.^2 .* acos(h ./ R) - h .* sqrt(R.^2 - h.^2);
end
