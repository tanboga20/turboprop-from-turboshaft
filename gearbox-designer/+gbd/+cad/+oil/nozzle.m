function p = nozzle(id, d, L, D)
%NOZZLE An oil jet: a turned insert with the bore the lubrication calculation asks for.
%   p = gbd.cad.oil.nozzle(id, d, L)
%   p = gbd.cad.oil.nozzle(id, d, L, D), a part of gbd.cad.newPart. Lengths in mm: d the bore
%   at the tip, L the length, D the outer diameter; left out it is gbd.cad.oil.size('nozzle_d'),
%   or d + 3 for a bore so large that the wall would get thinner than 1.5 mm.
%
%   Frame: the axis is Z, z = 0 the end the oil comes in, z = L the tip. The bore d is 2 d
%   long, the length for which gbd.calc.lube.circuit takes its flow; behind it the hole is
%   3 mm wide, or d + 1 for a larger bore, and holds a small strainer (not modelled).
%   Volume in closed form: pi/4 (D² L - 2 d³ - dw² (L - 2 d)), dw the wide hole.
%   Surfaces: outer (jet_seat), bore (jet_bore). The names carry the bore.
%   Error gbd:cad:oil:nozzle for sizes that make no jet.

if nargin < 4
    D = nozzleOuter(d);
end
wide = max(3, d + 1);
neck = min(2 * d, L);
if ~(d > 0 && L > 0 && D > wide)
    error('gbd:cad:oil:nozzle', 'No jet with the bore %.4g mm is %.4g mm wide and %.4g mm long.', d, D, L);
end
p = oilPart(id, 'nozzle', 'stainless', 'cad_part_oil_jet');
for lang = {'tr', 'en'}
    f = ['name_' lang{1}];
    p.(f) = sprintf('%s, Ø%s mm', p.(f), gbd.ui.fmt(d, lang{1}));
end
rz = [d / 2, L - neck; d / 2, L; D / 2, L; D / 2, 0; wide / 2, 0; wide / 2, L - neck];
if neck == L
    rz = [d / 2, 0; d / 2, L; D / 2, L; D / 2, 0];
end
p.profile = turned(flipud(rz));
V = pi / 4 * (D^2 * L - d^2 * neck - wide^2 * (L - neck));
p = made(p, {'d_bore', d, 'mm', 'calc:gbd.calc.lube.jets'; 'D', D, 'mm', 'rule:nozzle_d'; 'L', L, 'mm', 'layout'; ...
    'neck', neck, 'mm', 'calc:gbd.calc.lube.circuit'; 'd_wide', wide, 'mm', 'rule:nozzle_d'}, ...
    {'outer', 'jet_seat', D, 0, L, [0 0]; 'bore', 'jet_bore', d, L - neck, L, [0 0]}, ...
    {'Body', 'Shaft', struct('profile', p.profile)}, V);
end
