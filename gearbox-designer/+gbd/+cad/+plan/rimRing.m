function ring = rimRing(K)
%RIMRING The radii of the rim that a coupling lays on the front plate of the carrier.
%   ring = gbd.cad.plan.rimRing(K): K of gbd.cad.plan.coupling. [inner outer] radius [mm] of the
%   rim of a coupling with thin discs, [] for crowned splines.

ring = [];
if strcmp(K.type, 'diaphragm')
    ring = [K.r(2), K.rim_R];
end
end
