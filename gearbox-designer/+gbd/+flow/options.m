function o = options(fine)
%OPTIONS The settings of the flow mesh of one blade.
%   o = gbd.flow.options() or gbd.flow.options(fine) with fine 'coarse' (about 130,000 cells),
%   'normal' (about 320,000) or 'fine' (about 760,000), or a number: the steps along every
%   direction over those of the normal mesh.
%   Numbers of steps: .side along each side of the section, .edge round the nose and round the
%   tail (even), .wall layers square to the blade, .outer from there to the edge of the block,
%   .span along the blade, .above from the tip to the outer edge, .ring and .edge inside the
%   section above the tip, .up and .down before and behind the propeller.
%   Lengths over the propeller's radius: .far outer edge, .front and .back the ends of the space
%   before and behind the propeller, .turn from where on the space no longer turns with the
%   blade, .tip the step at the tip. .yplus the height of the first
%   layer in wall units.
if nargin == 0
    fine = 1;
elseif ~isnumeric(fine)
    fine = [0.74, 1, 1.34] * strcmp(fine, {'coarse'; 'normal'; 'fine'});
end
n = @(v) max(2, round(v * fine));
o = struct('fine', fine, 'side', 2 * n(20), 'edge', 2 * n(4), 'wall', n(34), 'outer', n(12), ...
    'span', n(40), 'above', n(18), 'ring', n(8), 'up', n(14), 'down', n(18), ...
    'far', 4, 'turn', 2, 'front', 5, 'back', 8, 'tip', 0.004 / fine, 'yplus', 2 / fine);
end
