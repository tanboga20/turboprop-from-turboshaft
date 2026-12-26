function s = strengthAt(T, id)
%STRENGTHAT What the casting of the housing bears when it is warm.
%   s = gbd.calc.housingfea.strengthAt(T, id): T the temperature of the housing [°C], id a grade of the material library
%   (gbd.mat.grade), A357 when left out. s has the fields
%     Rm, Rp    share of the tensile strength and of the yield strength at room temperature that is left
%     Rm_MPa, Rp_MPa   what is left [MPa]: these shares of the least strengths of the library
%     amplitude the stress amplitude the casting bears for 10^7 cycles between zero and a peak [MPa]
%     like      the grade the shares and the amplitude were measured on
%   Between the temperatures of a source there is a straight line, outside them the nearest value. Sources:
%     A357  AGARD-AG-299, Table 3.2.4 (p. 36), at each temperature the lowest up to 10,000 hours. Amplitude: Fig. 3.2.27,
%           a sand casting with a part of its skin unmachined, R = 0.1 and 90 % survival, 37 MPa
%     WE43  Luxfer MEL, data sheet DS 467: Fig. 2, and rotating bending in Fig. 1 and 5
%     ZE41  MIL-HDBK-5J, Fig. 4.3.6.1.1, and rotating bending in Luxfer MEL, data sheet DS 452, Fig. 6
%   Rotating bending is the mean of machined bars under a load that changes its sign. SKIN carries it to
%   the case of Fig. 3.2.27. It is what the same step costs A357 in AGARD-AG-299: 74 MPa in Fig. 3.2.38 against
%   37 (assumption of the app that the other alloys lose as much). Every amplitude is divided by the casting
%   factor 1.25. An alloy without a curve of its own has the shares of A357 or, of magnesium, of ZE41, and its
%   amplitude in the proportion of the tensile strengths.

SKIN = 37 / 74;
Cf = gbd.audit.limit('casting', 'L');
if nargin < 2 || isempty(id)
    id = 'A357';
end
g = gbd.mat.grade(id);
like = g.id;
if ~any(strcmp(like, {'A357', 'WE43', 'ZE41'}))
    like = 'A357';
    if strcmp(g.family, 'magnesium')
        like = 'ZE41';
    end
end
switch like                                          % [°C], shares of Rm and Rp, [°C], amplitudes [MPa]
    case 'WE43'
        x = [20 1 1; 100 270 / 277 1; 150 257 / 277 1; 200 240 / 277 172 / 181; 250 207 / 277 150 / 181];
        S = [20 85; 150 84; 250 72] .* [1 SKIN];
    case 'ZE41'
        x = [27 1 1; 93 0.865 0.89; 149 0.735 0.82; 199 0.59 0.68];
        S = [20 85; 150 68; 200 56] .* [1 SKIN];
    otherwise
        x = [24 1 1; 100 46 / 52 39 / 42; 149 23 / 52 21 / 42; 177 13 / 52 11 / 42; 204 10 / 52 7.5 / 42];
        S = [20 37; 21 37];
end
at = @(q, col) interp1(q(:, 1), q(:, col), min(max(T, q(1, 1)), q(end, 1)));
s = struct('Rm', at(x, 2), 'Rp', at(x, 3), 'Rm_MPa', NaN, 'Rp_MPa', NaN, 'amplitude', at(S, 2) / Cf, 'like', like);
[s.Rm_MPa, s.Rp_MPa] = deal(g.Rm * s.Rm, g.Rp02 * s.Rp);
if ~strcmp(like, g.id)
    s.amplitude = s.amplitude * g.Rm / gbd.mat.grade(like).Rm;
end
end
