function [t, source] = carrierPlate(s)
%CARRIERPLATE How thick the two plates of a planet carrier are [mm].
%   [t, source] = gbd.cad.plan.carrierPlate(s) for the stage s as sized: s.plate_t where the material of
%   the carrier asks for thicker plates (gbd.cad.plan.plates) or their twist does (res.detail.carriers of
%   gbd.calc.carrierfea.sizeCarriers, put into the stage by gbd.cad.plan.places), otherwise
%   carrier_plate_ratio times its face width b. source is that of a part's parameter, s.plate_from with
%   s.plate_t. The front plate of flexible pins is at least this thick (gbd.calc.housingfea.flexPin).

[t, source] = deal(gbd.cad.rule('carrier_plate_ratio') * s.b, 'rule:carrier_plate_ratio');
if isfield(s, 'plate_t') && ~isempty(s.plate_t)
    [t, source] = deal(s.plate_t, s.plate_from);
end
end
