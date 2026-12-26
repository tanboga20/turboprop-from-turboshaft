function [w, grow, t] = wallOf(in)
%WALLOF The wall thicknesses of the housing of a part plan.
%   [w, grow, t] = gbd.cad.plan.wallOf(in): in the inputs of the run with the choices of the plan,
%   as gbd.cad.plan.places hands them to the architectures. t [mm] are the thicknesses of the zones
%   (gbd.cad.plan.thickness): those of in.cad.walls; what it leaves out is in.cad.wall_mm, else
%   rule('housing_wall'). w is that of the shell. grow [mm] is how much larger the outline of the
%   housing becomes than in the design, which counts with that rule: the room inside stays the same.

x = struct();
if isfield(in, 'cad') && isfield(in.cad, 'walls') && isstruct(in.cad.walls)
    x = in.cad.walls;
end
if isfield(in, 'cad') && ~isempty(in.cad.wall_mm) && ~(isfield(x, 'shell') && ~isempty(x.shell))
    x.shell = in.cad.wall_mm;
end
t = gbd.cad.plan.thickness(x);
w = t.shell;
grow = 2 * (w - gbd.cad.rule('housing_wall'));
end
