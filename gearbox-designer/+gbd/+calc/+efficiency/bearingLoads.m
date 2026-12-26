function b = bearingLoads(res)
%BEARINGLOADS The load and the speed of the bearings of a design.
%   b = gbd.calc.efficiency.bearingLoads(res) for a gbd.run result with a design is a struct
%   array with an element per bearing item of gbd.calc.efficiency.designLosses, at the
%   maximum continuous power: part (the key of that item), n [rpm] and the load of one
%   bearing, F_t [N] that follows the torque and F_0 [N] that does not; together
%   hypot(F_t, F_0). For a four-point bearing (QJ) the load is Palmgren's 1.5 times the axial
%   force. F_0 of a planet bearing is the centrifugal force of the planet. The same numbers
%   make the losses (private/designData), so that a bearing has one load in all of the app.

[f0, f1] = gbd.calc.efficiency.bearingFactors();
X = designData(res, f0, f1);
b = X.bearing;
end
