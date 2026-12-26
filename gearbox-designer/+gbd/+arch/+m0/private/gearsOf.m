function g = gearsOf(s)
% The pinion and the gear of the stage s on their shafts, as gbd.arch.layout.gearFit
% takes them.
g = struct('name', {'1', '2'}, 'shaft', {'in', 'prop'}, 'd', {s.g.d1, s.g.d2}, 'm', s.mn);
end
