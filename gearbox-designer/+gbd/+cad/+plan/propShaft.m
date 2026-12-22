function x = propShaft(L, in, stations, b)
%PROPSHAFT The propeller shaft of a design, as gbd.cad.plan.shaftPart takes it.
%   x = gbd.cad.plan.propShaft(L, in, stations, b): stations what the shaft carries behind
%   its outer bearings b (gbd.cad.plan.bearingRow). The last of b ends at the front face of the
%   housing, and the flange stands flange_gap in front of it. Its size and its bolt holes are
%   those of in.prop_flange (gbd.cad.plan.propFlange). The mass model is
%   gbd.arch.layout.propShaftMass.

x = struct('sh', L.prop.sh, 'stations', [stations, gbd.cad.plan.station(b)], ...
    'flange', b(end).z + b(end).B + gbd.cad.rule('flange_gap'), 'xy', [0 0], 'src', 'L.prop.sh.', ...
    'mass', gbd.arch.layout.propShaftMass(L.prop.sh, in), 'pattern', in.prop_flange);
end
