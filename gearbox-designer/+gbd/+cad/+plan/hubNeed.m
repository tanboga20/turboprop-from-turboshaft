function N = hubNeed(T, S)
%HUBNEED How long each hub diameter has to be over the spline of a shaft.
%   N = gbd.cad.plan.hubNeed(T, S): T [N·m] and the spline S as in gbd.cad.plan.splineHub. N has
%   the fields D, the whole hub diameters from the smallest over the teeth on [mm], L, the length
%   from which the stresses of gbd.calc.shafthub.splineHub pass for each [mm], and full, the
%   diameter with the usual rim over the teeth, which the hub takes where it has the room.
%   Both stresses of the teeth fall with 1/L, the twist of the hub does not hang on it (Inf).

in = gbd.calc.defaults(gbd.calc.shafthub.spec());
g = gbd.calc.shafthub.spline(S.m, S.z, in.spline_root, in.esv_mm);
N.D = floor(g.D_ei) + 1:3 * ceil(g.D_ei);
h = gbd.calc.shafthub.splineHub(T, g, 1, N.D);
N.L = h.sigma_t / in.sigt_MPa;
N.L(h.tau_h > in.sigt_MPa / sqrt(3)) = Inf;
N.full = ceil(g.D_ei + 2 * gbd.cad.rule('rim_modules') * S.m);
end
