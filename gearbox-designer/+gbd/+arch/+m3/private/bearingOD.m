function D = bearingOD(d)
% The outer diameter of a main bearing of bore d [mm] in the rough mass model (legacy
% rgb_mass 'bearing': D = 1.6 d + 20).
D = 1.6 * d + 20;
end
