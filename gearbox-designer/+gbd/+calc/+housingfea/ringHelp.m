function g = ringHelp(s)
%RINGHELP What the steel rings in a bearing seat take from its housing.
%   g = gbd.calc.housingfea.ringHelp(s): s a seat with D and B, the diameter and the width of the bore of
%   the housing [mm], and steel, the walls of the outer ring of the bearing and of a liner round it [mm], 0 for
%   none. g, 9x1, holds for the parts of a pressure as gbd.calc.housingfea.bearingPressure orders them: where the
%   bore moves outwards by the parts w (conjugate to the pressures of gbd.calc.housingfea.coupling), g .* w of
%   the pressure stays in the rings and does not reach the housing [N/mm].
%
%   Each ring is a curved beam that lies on the bore and slides on it without friction. A pressure
%   p cos(n θ) bends a ring of the mean radius r by M = p r² cos(n θ)/(n² - 1), so its bore moves by
%     w_n = p r⁴ / (E I (n² - 1)²),   n = 2, 4, 6,   and by w_0 = p r² / (E A) for an even pressure.
%   The part cos θ moves the ring as a whole: the housing carries all of it. The bending moment is that
%   of the ring cases of Roark: a single force F on a ring in shear flow has F r/π sum 1/(n² - 1) = 0.2387 F r.
%   The liner is pressed in and touches all round. The outer ring is loose in it and touches on the
%   loaded side only: half of its stiffness counts (assumption of the app; with rings of 14 mm in walls of
%   10 to 40 mm the stress is then up to 23 % higher than with the contact worked out, never lower).
%   Bearing steel: 208,000 MPa (NSK, as in gbd.therm.play).

E = 208000;
n = [0 1 1 2 2 4 4 6 6].';
g = zeros(9, 1);
if ~isfield(s, 'steel') || isempty(s.steel)
    return
end
[ring, liner] = deal(s.steel(1), s.steel(2));
for t = [ring, liner; s.D / 2 - liner - ring / 2, s.D / 2 - liner / 2; 0.5, 1]
    if t(1) > 0
        r = max(t(2), t(1) / 2);
        k = t(3) * E * t(1)^3 / 12 * (n.^2 - 1).^2 / r^3 / (s.D / 2);   % pressure per movement of the bore
        k(1) = t(3) * E * t(1) / r / (s.D / 2);
        g = g + k .* (pi * s.D / 2 * s.B) ./ (4 * (1 + (n == 0)));
    end
end
end
