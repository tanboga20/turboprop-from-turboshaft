function c = crownFor(X, M, SH_min, SF_min, advise)
%CROWNFOR The crown of the planets in whole µm, and what is left of the safety of their meshes.
%   c = gbd.calc.housingfea.crownFor(X, M, SH_min, SF_min): X the balances of the carrier as
%   gbd.calc.housingfea.planetTilt takes them, one per load case; M a struct array of the meshes of
%   all cases in the same order, as gbd.calc.housingfea.correction takes them. Nothing here solves
%   the housing: the tilts of housing and shaft stand in X, from the finite elements or from an
%   estimate. One call takes about a second.
%   A fifth input false leaves out width and tilt, which take most of the time (they are then 1).
%   With the field over of M the crown is that for the load of the rating.
%   Fields of c: um, the crown, rounded up; per mesh f [µm], K, SH and SF with it; ok, whether all
%   are kept; width and tilt as gbd.calc.housingfea.correction gives them.

of = @(C, s, q) gbd.calc.housingfea.planetTilt(X, C, s, q);
if nargin < 5 || advise
    r = gbd.calc.housingfea.correction(M, SH_min, SF_min, of);
else
    r = gbd.calc.housingfea.correction(M, SH_min, SF_min, of, NaN);
end
um = ceil(r.crown - 1e-6);
r1 = gbd.calc.housingfea.correction(M, SH_min, SF_min, of, um);
c = struct('um', um, 'f', r1.f, 'K', r1.K, 'SH', r1.SH, 'SF', r1.SF, 'ok', all(r1.score >= 1), 'width', r.width, ...
    'tilt', r.tilt);
end
