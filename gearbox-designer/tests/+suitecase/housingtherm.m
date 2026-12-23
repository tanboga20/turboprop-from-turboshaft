function c = housingtherm()
%HOUSINGTHERM The cases of the page on the thermal deformation of the housing for
%   CalcSuiteTest (its header describes the fields): heat in one wall alone tilts the axes and
%   stresses the housing, a coarse mesh is not converged, and tables with a gap leave the heat
%   balance open. The second method is driven without its toolbox, by the same gap.

S = gbd.calc.housingtherm.spec();
d = gbd.calc.defaults(S);
hot = d.seats;
hot.Q_W(2) = 12000;
gap = d.seats;
gap.Q_W(1) = NaN;
c.findings = {
    struct('seats', hot), {'tilt'}, 'finding', {'housingtherm_tilt'}
    struct('sigma_MPa', 10, 'seats', hot), {'stress'}, 'finding', {'housingtherm_stress'}
    struct('h_mm', 60), {'mesh_convergence'}, 'finding', {'housingtherm_mesh_convergence'}
    struct('seats', gap), {'heat_balance'}, 'not_evaluated', {'housingtherm_heat'}
    struct('seats', gap, 'housingtherm_second', 'pde'), {'second_method'}, 'not_evaluated', {'housingtherm_heat'}
    };
c.modes = {'housingtherm_second'};
c.optional = {'walls'};                         % a housing may have no other inner wall
end
