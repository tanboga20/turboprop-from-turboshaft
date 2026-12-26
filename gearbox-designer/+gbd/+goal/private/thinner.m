function n = thinner(d, in)
%THINNER How many steps gbd.size.sections goes below the diameters d [mm] of shafts.
lim = gbd.size.limits();
n = floor((1 - (1 - lim.thin^4)^(1 / 3)) * d / in.shaft_step);
end
