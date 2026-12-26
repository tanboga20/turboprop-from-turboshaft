function D = nozzleOuter(d)
%NOZZLEOUTER The outer diameter [mm] of an oil jet with the bore d [mm].
%   That of gbd.cad.oil.size('nozzle_d'), larger where the wall would get thinner than the
%   1.5 mm of its thinnest wall (assumption of the app: a thread or a press fit needs it).

D = max(gbd.cad.oil.size('nozzle_d'), d + 3);
end
