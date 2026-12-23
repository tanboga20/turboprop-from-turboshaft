function n_cr = critical(sh, L, discs, in)
%CRITICAL The first bending critical speed of a shaft of the box with its gears.
%   n_cr = critical(sh, L, discs, in) [rpm]: sh with the outer diameter d_o and the bore d_i [mm]
%   of the shaft, L the span between its bearings [mm], discs a struct array of its gears with x
%   [mm] and m [kg], in the inputs of the design (gbd.arch.baseInputs). The speed of the shaft
%   alone and that with each gear at its place (gbd.calc.shaft.critical) are added by Dunkerley's
%   formula, 1/n^2 = sum(1/n_k^2).

mat = struct('E', in.shaft_E, 'rho', in.rho_steel);
[~, ~, n_shaft] = gbd.calc.shaft.critical('simply_supported', sh.d_o, sh.d_i, L, 0, [], [], mat);
flex = 1 / n_shaft^2;
for d = reshape(discs, 1, [])
    [~, n_disc] = gbd.calc.shaft.critical('simply_supported', sh.d_o, sh.d_i, L, d.m, [], d.x, mat);
    flex = flex + 1 / n_disc^2;
end
n_cr = 1 / sqrt(flex);
end
