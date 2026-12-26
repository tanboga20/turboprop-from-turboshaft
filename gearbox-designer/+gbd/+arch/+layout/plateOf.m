function t = plateOf(b, in, r)
%PLATEOF The thickness of the plates of a planet carrier [mm].
%   t = gbd.arch.layout.plateOf(b, in, r): b the width of the planets, in the inputs of the
%   calculation, r gbd.arch.layout.drawnRules. The rule carrier_plate_ratio times b; in an alloy
%   that needs thicker plates (in.carrier_plate, gbd.mat.put) times its factor, up to the next whole
%   millimetre, as gbd.cad.plan.plates draws them.

t = r.carrier_plate_ratio * b;
if isfield(in, 'carrier_plate')
    t = ceil(in.carrier_plate * t - 1e-9);
end
end
