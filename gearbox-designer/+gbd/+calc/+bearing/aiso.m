function a = aiso(kind, kappa, x)
%AISO The life modification factor a_ISO of ISO 281:2007 by its simplified relations.
%   a = gbd.calc.bearing.aiso(kind, kappa, x) is a_ISO of a radial bearing of kind 'ball'
%   or 'roller' at the viscosity ratio kappa for each x = e_C C_u / P (arrays of sizes that
%   go together, or one number), by ISO 281:2007, 9.3.3.4:
%     ball    Equations (31) to (33): a = 0.1 [1 - (2.5671 - c1/kappa^c2)^0.83 x^(1/3)]^-9.3
%     roller  Equations (34) to (36): a = 0.1 [1 - (1.5859 - c1/kappa^c2) x^0.4]^-9.185
%   with c1, c2 of the three ranges 0.1 <= kappa < 0.4, 0.4 <= kappa < 1 and
%   1 <= kappa <= 4. A kappa above 4 is taken as 4; below 0.1 (or NaN) the standard gives
%   no value and a is NaN. a_ISO is limited to 50: a bracket at or below zero, or a value
%   above 50, gives 50. A NaN x gives NaN.
%   Error gbd:calc:bearing:kind for another kind (a programming error).

ok = isfinite(kappa) & kappa >= 0.1;
kappa = min(kappa, 4);
kappa(~ok) = 1;
c1 = [1.3993, 1.2348, 1.2348];
c2 = [0.054381, 0.19087, 0.071739];
if strcmp(kind, 'ball')
    c1 = [2.2649, 1.9987, 1.9987];
end
j = 3 - (kappa < 1) - (kappa < 0.4);
[c1, c2] = deal(reshape(c1(j), size(j)), reshape(c2(j), size(j)));
switch kind
    case 'ball'
        bracket = 1 - (2.5671 - c1 ./ kappa.^c2).^0.83 .* x.^(1 / 3);
        m = -9.3;
    case 'roller'
        bracket = 1 - (1.5859 - c1 ./ kappa.^c2) .* x.^0.4;
        m = -9.185;
    otherwise
        error('gbd:calc:bearing:kind', 'aiso: the kind must be ''ball'' or ''roller'', not ''%s''.', kind);
end
a = min(0.1 * max(bracket, realmin).^m, 50);    % a broken power of a negative bracket is complex
a(isnan(bracket) | ~ok) = NaN;
end
