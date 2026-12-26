function env = envelope(s1, s2, g)
% The housing envelope of a pair of stages at its offset g, a shell of stadium section
% around the input and propeller axes (rgb_mass('housing')): a = e; D_z covers the output
% gear and the two idlers, their gears and pinions at ±y from the plane of the axes, plus
% 30 mm; L_g = (b_1 + 60) + (b_2 + 60) + 200, 60 mm beside each stage and 200 mm for the
% propeller bearings and the seal (the allowances of rgb_layout; an assumption of the app).
env = struct('a', g.e, 'D_z', max([s2.g.da2, 2 * g.y + s1.g.da2, 2 * g.y + s2.g.da1]) + 30, ...
    'L_g', (s1.b + 60) + (s2.b + 60) + 200);
end
