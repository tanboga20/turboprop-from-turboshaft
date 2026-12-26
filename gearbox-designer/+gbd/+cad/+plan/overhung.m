function f = overhung(p, z, b)
%OVERHUNG The finding of a gear that sits behind the bearings of the propeller shaft.
%   f = gbd.cad.plan.overhung(p, z, b): p the part of the shaft, z [mm] the middle of the
%   gear and b the bearings of the shaft (gbd.cad.plan.bearingRow).
%
%   The shaft calculation has the gear midway between two rollers (gbd.arch.layout.
%   gearPropShaft), where each takes half of its force F. In the plan it stands the length o
%   behind the inner roller, and with the span s the inner roller takes F (1 + o/s). f names
%   that factor; [] for a gear between the rollers.

r = b(strcmp({b.kind}, 'roller'));
mid = sort([r.z] + [r.B] / 2);
o = mid(1) - z;
f = [];
if o > 0
    f = gbd.cad.plan.finding('gear_overhung', {p.name_tr, p.name_en}, ...
        round(1 + o / (mid(2) - mid(1)), 2));
end
end
