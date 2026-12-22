function c = planetary()
%PLANETARY The cases of the planetary stage calculator for CalcSuiteTest that it keeps
%   outside that file (its header describes the fields): the mesh sweep, driven by five
%   planets that collide, whose warning is that of the neighbouring planets.

c.findings = {struct('Np', 5), {'mesh_sweep'}, 'finding', {'planetary_neighbour'}};
end
