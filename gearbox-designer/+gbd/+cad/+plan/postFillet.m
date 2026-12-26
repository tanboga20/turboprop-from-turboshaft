function r = postFillet(w, side, gap, D)
%POSTFILLET The fillet between the posts of a planet carrier and its plates [mm].
%   r = gbd.cad.plan.postFillet(w, side, gap, D): w the width of a post along the circumference, side =
%   [r0 r1] the radii between which its two flat faces beside the planets run, gap the distance between
%   the plates and D their diameter. 0 where a post has no flat face.
%
%   The radius is the clearance beside the planets (the rule running_clearance). The fillet then ends on
%   the plate right where the planet begins, so nothing comes nearer to the planet than the plate itself.
%   It is smaller where two fillets would meet between the plates or the edge of the plates is too near.
%   gbd.cad.part.carrier draws this radius and gbd.mat.carrierFatigue counts what is drawn.

r = 0;
if diff(side) < 1e-9
    return
end
r = min([gbd.cad.rule('running_clearance'), gap / 2, sqrt((D / 2)^2 - side(2)^2) - w / 2]);
r = max(0, floor(10 * r + 1e-6) / 10);
end
