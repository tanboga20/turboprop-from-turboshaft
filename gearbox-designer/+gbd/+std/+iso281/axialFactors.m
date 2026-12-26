function [e, Y, X] = axialFactors(q)
%AXIALFACTORS The load factors of a deep groove ball bearing under an axial load.
%   [e, Y, X] = gbd.std.iso281.axialFactors(q), q = f0 Fa/C0 the relative axial load, gives
%   the limit e of Fa/Fr and the factors of P = X Fr + Y Fa above it.
%
%   The factors follow from the angle a under which the balls carry the axial load. It
%   starts at 5 degrees and grows with the load. The relation is that of
%   ISO/TR 1281-1:2021, 7.2.2.2 and (77):
%       (cos 5°/cos a - 1)^(3/2) sin a = (c/(2 r/Dw - 1))^(3/2) q
%   with c = 0.00043871 and the groove radius 2 r/Dw = 1.035, and
%       Y = k cot a (at least 1),   e = 1.05 tan a,   X = 0.56.
%   The report has k = 0.4/(1 - 0.4 sin 5°) = 0.41445. The app takes 0.416: ISO 281:2007,
%   Table 3 holds rounded values, and with 0.416 the formula runs through their middle.
%   Compared with that table on 2026-12-23: Y within 0.5 %, e within 0.007. The life of a
%   bearing comes out within 1.5 % (with 0.41445 up to 2.5 % longer).

a0 = deg2rad(5);
k = 0.416;
load = (0.00043871 / 0.035)^1.5 * q;
lo = repmat(a0, size(q));
hi = repmat(atan(k), size(q));          % where Y reaches 1
for n = 1:60
    a = (lo + hi) / 2;
    above = (cos(a0) ./ cos(a) - 1).^1.5 .* sin(a) > load;
    hi(above) = a(above);
    lo(~above) = a(~above);
end
a = (lo + hi) / 2;
Y = max(k ./ tan(a), 1);
e = 1.05 * tan(a);
X = 0.56;
end
