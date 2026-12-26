function p = clamp(id, c)
%CLAMP A loop clamp with a rubber cushion that holds an oil tube on a post of the housing.
%   p = gbd.cad.oil.clamp(id, c), a part of gbd.cad.newPart without its places, for a row c of
%   gbd.cad.oil.clamps. A bought part. Lengths in mm.
%
%   Frame: Z along the tube with z = 0 the middle of the clamp, X towards the screw, Y away from
%   the housing. One body: the round of the loop with its cushion, the two ends of the band on each
%   other as a flat tab at its foot, the hole of the tube and that of the screw. The cushion fills
%   what is left between the band and the tube.
%   Volume in closed form: the area of the round and of the tab beside it, less that of the tube,
%   times the width, less the hole of the screw. fill is the share of the steel band in it: the
%   mass is that of the band, as the page of the clamp gives neither the mass nor the thickness
%   of the cushion.

[R, t, W, d] = deal(c.R, 2 * c.band, c.width, c.od);
E = c.reach + W / 2;
h = R - t;
x = sqrt(R^2 - h^2);                                       % where the tab leaves the round
rows = {[0 -R; E -R], []; [E -R; E -h], []; [E -h; x -h], []; ...
    [x -h; 0 R], [0 0]; [0 R; -R 0], [0 0]; [-R 0; 0 -R], [0 0]};
for k = size(rows, 1):-1:1
    kind = {'line', 'arc'};
    outline(k) = struct('type', kind{1 + ~isempty(rows{k, 2})}, 'p', rows{k, 1}, 'c', rows{k, 2}, 'ccw', ~isempty(rows{k, 2}));
end
tab = E * t - (R^2 * acos(h / R) - h * x) / 2;             % half of the segment lies in the round
hole = pi / 4 * c.hole^2 * t;
volume = (pi * R^2 + tab - pi / 4 * d^2) * W - hole;
band = (pi * (R^2 - (R - c.band)^2) + tab) * W - hole;

p = oilPart(id, 'equipment', 'steel_304', 'cad_part_oil_clamp');
p.grade = '304';                                           % a bought part has none by its kind (gbd.mat.today)
name = gbd.calc.shared.say('cadoil_clamp_name', d);
[p.name_tr, p.name_en] = name{:};
p.make_buy = 'buy';
p.fill = band / volume;
p = made(p, {'D', d, 'mm', 'calc:gbd.cad.oil.routes'; 'size', c.bore, 'mm', 'data/cad/oil_clamps.csv'; ...
    'width', W, 'mm', 'data/cad/oil_clamps.csv'; 'reach', c.reach, 'mm', 'data/cad/oil_clamps.csv'; ...
    'band', c.band, 'mm', 'data/cad/oil_clamps.csv'; 'cushion', gbd.cad.oil.size('clamp_cushion'), 'mm', 'rule:clamp_cushion'}, ...
    {'grip', 'clamp_bore', d, -W / 2, W / 2, [0 0]}, ...
    {'Body', 'Pad', struct('outline', outline, 'circles', [], 'z0', -W / 2, 'z1', W / 2); ...
    'Bore', 'Pocket', struct('outline', [], 'circles', [0 0 d], 'z0', -W / 2, 'z1', W / 2); ...
    'Hole', 'Drill', struct('from', [c.reach, -h, 0], 'to', [c.reach, -R, 0], 'd', c.hole)}, volume);
end
