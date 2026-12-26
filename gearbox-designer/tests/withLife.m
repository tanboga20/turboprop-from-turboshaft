function L = withLife(L, in)
%WITHLIFE A legacy M1 design with its gears rated over the mission.
%   L = withLife(L, in) gives the design L of legacy rgb_search on the inputs in with its two
%   stages as the app rates them (gbd.arch.stage.parallelSize and planetStage, at the module
%   and the face width of L): the same geometry, loads and bearing, and the safety factors of
%   the gears with the life factors of the mission in.mission. The entry builders take it.
%
%   Shared helper of the tests (not a test itself).

one = in;
one.modules = L.s1.mn;
L.s1 = gbd.arch.stage.parallelSize(L.t.z1, L.t.z2, in.T_PT, in.n_PT, one, 'helical');
L.s2 = gbd.arch.stage.planetStage(L.t.zs, L.t.zp, L.t.zr, L.t.N, L.s2.m, L.s2.b, ...
    in.T_PT * L.t.u1, in.n_PT / L.t.u1, in);
end
