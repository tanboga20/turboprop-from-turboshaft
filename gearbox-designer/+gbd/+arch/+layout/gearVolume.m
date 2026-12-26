function V = gearVolume(d, m, b, bore, r)
%GEARVOLUME The volume of a gear with its teeth, rim, web and hub (gbd.cad.part.gear) [mm^3].
%   V = gbd.arch.layout.gearVolume(d, m, b, bore, r): pitch diameter, module, face width and bore
%   [mm], arrays that expand against each other, and r of gbd.arch.layout.drawnRules. A gear with
%   little room between its rim and its hub is a plain disc.

ri = d / 2 - (1.25 + r.rim_modules) * m;
rh = r.hub_ratio * bore / 2;
web = ri - rh > r.web_min_rims * r.rim_modules * m;
V = (gbd.arch.layout.toothedArea(d, m, 1) - pi / 4 * bore.^2) .* b ...
    - web .* (pi * (ri.^2 - rh.^2) * (1 - r.web_ratio) .* b);
end
