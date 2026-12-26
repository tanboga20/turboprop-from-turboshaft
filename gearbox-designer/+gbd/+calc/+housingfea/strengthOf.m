function s = strengthOf(H, peak, in)
%STRENGTHOF How much stress each zone of a housing has left.
%   s = gbd.calc.housingfea.strengthOf(H, peak, in): H the housing (gbd.calc.housingfea.readHousing), peak mx9
%   the largest von Mises stress of each zone (gbd.calc.housingfea.zoneNames) with its nominal
%   thickness [MPa], a row for each mesh it was solved with (gbd.calc.housingfea.meshPair): the largest counts.
%   in has the strengths Rp_MPa, Rm_MPa and Sa_MPa and the casting factor Cf of the tool. Each field of s but
%   thin and sigma is 1x9:
%     thin     the stress where the casting comes out as thin as its tolerance allows
%              (gbd.cad.castTolerance): a wall that carries a bending moment, so with the square. That of the
%              ribs is also raised by the factor of gbd.calc.housingfea.ribRead
%     yield    R_p0.2 / (C_f thin)
%     rupture  R_m / (1.5 C_f thin), for 1.5 times the load (14 CFR 25.303)
%     fatigue  the amplitude the casting bears over half the stress: it grows from zero to its peak once a
%              flight. NaN without that amplitude
%   sigma is the largest of thin.

ULTIMATE = gbd.audit.limit('ultimate_load', 'U');
t = gbd.calc.housingfea.zoneWalls(H);
s.thin = max(peak, [], 1) .* gbd.calc.housingfea.thinGrowth(t);
rib = strcmp(gbd.calc.housingfea.zoneNames(), 'rib');
[~, more] = gbd.calc.housingfea.ribRead(H);
s.thin(rib) = more * s.thin(rib);
s.sigma = max(s.thin);
s.yield = in.Rp_MPa ./ (in.Cf * s.thin);
s.rupture = in.Rm_MPa ./ (ULTIMATE * in.Cf * s.thin);
s.fatigue = NaN(size(s.thin));
if isfield(in, 'Sa_MPa') && ~isempty(in.Sa_MPa)
    s.fatigue = in.Sa_MPa ./ (s.thin / 2);
end
end
