function c = housingfea()
%HOUSINGFEA The cases of the housing tool for CalcSuiteTest (its fields are described there).
%   All but the convergence are driven without a new solution of the finite elements: heavier
%   loads and other speeds only combine what the defaults have solved. The two meshes of the
%   page converge, so that check is driven by elements it cannot build with; HousingFeaTest
%   has its finding, with a much coarser second mesh.

in = gbd.calc.defaults(gbd.calc.housingfea.spec());
heavy = in.seats;
for f = {'Fx_N', 'Fy_N', 'Fz_N', 'Mz_Nm'}
    heavy.(f{1}) = 100 * heavy.(f{1});
end
none = in.seats;
for f = {'Fx_N', 'Fy_N', 'Fz_N', 'Mz_Nm'}
    none.(f{1}) = 0 * none.(f{1});
end
apart = in.outline;
apart.x_mm(1) = 40;
c.findings = {
    struct('seats', heavy, 'Rp_MPa', 100), {'mesh_tilt', 'yield'}, 'finding', {'housingfea_tilt', 'housingfea_yield'}
    struct('seats', heavy, 'Rm_MPa', 100), {'rupture'}, 'finding', {'housingfea_rupture'}
    struct('nin_rpm', 23000), {'resonance'}, 'not_evaluated', {'housingfea_resonance'}
    struct('outline', apart), {'mesh_convergence'}, 'not_evaluated', {'housingfea_mirror'}
    };
c.optional = {'walls'};                         % a housing may have no other inner wall
c.whole = {'blades', 'rib_n', 'cpl_n'};
c.whole_set = struct('rib_n', 8, 'rib_t_mm', 6, 'rib_L_mm', 60, 'cpl_n', 5);
c.modes = {'housingfea_support'};
c.zero_load = {struct('seats', none)};
end
