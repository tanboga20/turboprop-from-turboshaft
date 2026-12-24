function m = meshOf(in)
%MESHOF The mesh of the inputs of the page, as gbd.calc.film.path takes it.
%   m = gbd.calc.film.meshOf(in) for the inputs in of gbd.calc.film.spec, with the fields of
%   gbd.calc.film.path, Ra and K_rest (gbd.calc.film.isoPath). An empty tip diameter stays [], the standard tooth.

m = struct('z1', in.z1, 'z2', in.z2, 'mn', in.mn_mm, 'alpha_n', in.alphan_deg, 'beta', in.beta_deg, 'b', in.b_mm, ...
    'x1', in.x1, 'x2', in.x2, 'internal', strcmp(char(in.pair_type), 'internal'), 'da1', in.da1_mm, 'da2', in.da2_mm, ...
    'T1', in.T1_Nm, 'n1', in.n1_rpm, 'K', in.K, 'K_rest', in.K_rest, 'Ra', in.Ra_um, 'relief', strcmp(char(in.tip_relief), 'yes'), ...
    'driver', 1 + strcmp(char(in.film_driver), 'gear2'));
end
