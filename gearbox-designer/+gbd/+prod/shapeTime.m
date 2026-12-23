function t = shapeTime(d, H, h, v, f, fr)
%SHAPETIME The cutting time of shaping the teeth of a gear.
%   t = gbd.prod.shapeTime(d, H, h, v, f, fr) = sum((pi d/f + h/fr) 2 H/(1000 v)) [min] over the
%   cuts
%     d    reference diameter of the gear [mm]
%     H    length of the stroke: face width and overrun [mm]
%     h    depth of each cut [mm]
%     v    mean cutting speed of each cut [m/min]
%     f    feed along the reference circle per double stroke, of each cut [mm]
%     fr   radial feed per double stroke [mm]
%   The cutter makes 1000 v/(2 H) double strokes a minute: h/fr of them to reach the depth and
%   pi d/f while the gear turns once. From the kinematics of the process.

t = sum((pi * d ./ f + h ./ fr) .* 2 .* H ./ (1000 * v));
end
