function c = housingtherm()
%HOUSINGTHERM The cases of the page on the thermal deformation of the housing for
%   CalcSuiteTest (its header describes the fields): heat in one wall alone tilts the axes and
%   stresses the housing, elements as large as the housing takes leave the mesh unproven, coarse
%   ones in a large housing with thin walls change the result, and tables with a gap leave the heat
%   balance open. The second method is driven without its toolbox, by the same gap.

S = gbd.calc.housingtherm.spec();
d = gbd.calc.defaults(S);
hot = d.seats;
hot.Q_W(2) = 12000;
gap = d.seats;
gap.Q_W(1) = NaN;
large = struct('wall_mm', 3, 'h_mm', 160, 'L_mm', 8 * d.L_mm, 'joint_mm', 8 * d.joint_mm);
for f = {'outline', 'seats', 'walls'}
    T = d.(f{1});
    mm = endsWith(T.Properties.VariableNames, '_mm');
    T{:, mm} = 8 * T{:, mm};
    large.(f{1}) = T;
end
c.findings = {
    struct('seats', hot), {'tilt'}, 'finding', {'housingtherm_tilt'}
    struct('sigma_MPa', 10, 'seats', hot), {'stress'}, 'finding', {'housingtherm_stress'}
    struct('h_mm', 60), {'mesh_convergence'}, 'not_evaluated', {'housingtherm_same_mesh'}
    large, {'mesh_convergence'}, 'finding', {'housingtherm_mesh_convergence'}
    struct('seats', gap), {'heat_balance'}, 'not_evaluated', {'housingtherm_heat'}
    struct('seats', gap, 'housingtherm_second', 'pde'), {'second_method'}, 'not_evaluated', {'housingtherm_heat'}
    };
c.modes = {'housingtherm_second'};
c.whole = {'rib_n'};
c.whole_set = struct('rib_n', 8, 'rib_t_mm', 6, 'rib_L_mm', 60);
c.optional = {'walls'};                         % a housing may have no other inner wall
end
