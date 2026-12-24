function d = sleeveOf(d, D_in, w, slot)
%SLEEVEOF The outer diameter of the sleeve round a ring gear, joined to the shell where it is near.
%   d = gbd.cad.plan.sleeveOf(d, D_in, w): d [mm] the diameter its own wall asks for, D_in the
%   inner diameter of the shell round it, w the thickness of the shell. A slot between the
%   two that is narrower than rule('cast_slot_min') cannot be cast: the thin core would break. The
%   sleeve then reaches the middle of the shell, and the two are one wall. slot is that rule, if it
%   is at hand; d and D_in may be arrays that expand against each other.

if nargin < 4
    slot = gbd.cad.rule('cast_slot_min');
end
middle = D_in + w + zeros(size(d));
d = d + zeros(size(D_in));
near = d > D_in - 2 * slot & d < middle;
d(near) = middle(near);
end
