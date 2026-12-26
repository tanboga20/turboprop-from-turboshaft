function c = planetary()
%PLANETARY The cases of the planetary stage calculator for CalcSuiteTest that it keeps
%   outside that file (its header describes the fields): the mesh sweep, driven by five
%   planets that collide, whose warning is that of the neighbouring planets. The life of the
%   planet bearing with a tilted pin uses its inputs only where a play is given.

c.findings = {struct('Np', 5), {'mesh_sweep'}, 'finding', {'planetary_neighbour'}};
c.more_modes = {struct('play_um', 30)};
end
