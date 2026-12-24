function life = parallelLife(z1, z2, n, contacts, in)
%PARALLELLIFE The life factors of the pinion and the gear of a parallel stage.
%   life = gbd.arch.stage.parallelLife(z1, z2, n, contacts, in) is that of
%   gbd.arch.stage.gearLife for the teeth z1 and z2, the speed n [rpm] of the pinion and
%   contacts = [c1 c2], how often a tooth of each meets a mate in a turn of its own. z1, z2
%   and n may be columns, a row for each design.

one = ones(size(z1 .* n));
life = gbd.arch.stage.gearLife(in, [n * contacts(1) .* one, n * contacts(2) .* (z1 ./ z2)], {'case', 'case'});
end
