function kg = housingMass(res, P, id)
%HOUSINGMASS The mass of the castings of a design in another alloy, with the walls it needs there [kg].
%   kg = gbd.mat.housingMass(res, P, id): res a gbd.run result with a design, P its part plan
%   (gbd.cad.partPlan), id a grade of the library that can be a housing.
%   An estimate: the castings are drawn with the walls of A357, and a wall in another alloy is as much
%   thicker as gbd.mat.massFigure says: as stiff against bending and as strong. It only puts the alloys in
%   order before a wall is sized. The sizing by the loads (gbd.calc.housingfea.sizeDesign) knows the alloy
%   in use, but takes minutes for each one. For the T56 it made WE43 0.68 times as heavy as A357, against 0.81 here.

parts = P.parts(strcmp({P.parts.kind}, 'housing'));
drawn = sum([parts.mass_kg] .* [parts.qty]) / res.R.in.rho_al;          % the metal as drawn [mm3]
kg = drawn * gbd.mat.massFigure('housing', id, res.params, []);
end
