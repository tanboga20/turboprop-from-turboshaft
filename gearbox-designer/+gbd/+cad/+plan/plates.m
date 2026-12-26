function L = plates(L, in)
%PLATES The plates of the planet carriers of a design, for the alloy of the carrier.
%   L = gbd.cad.plan.plates(L, in): L a design of any architecture, in its inputs. The rule
%   carrier_plate_ratio is that of a carrier of 4340. A weaker or softer alloy gets plates that are
%   gbd.mat.plateFactor times as thick, up to the next whole millimetre: each stage with a carrier then has
%   plate_t [mm] and plate_from, what gbd.cad.plan.carrierPlate reads. With 4340, or a stronger alloy, L comes
%   back as it is.

f = gbd.mat.plateFactor(gbd.mat.of(in, 'carrier'));
if f <= 1
    return
end
for k = {'s', 's1', 's2'}
    if isfield(L, k{1}) && isfield(L.(k{1}), 'dp') && isfield(L.(k{1}), 'b')
        t = f * gbd.cad.rule('carrier_plate_ratio') * L.(k{1}).b;
        L.(k{1}).plate_t = ceil(t - 1e-9);
        L.(k{1}).plate_from = 'calc:gbd.mat.plateFactor';
    end
end
end
