function c = toothfea()
%TOOTHFEA The cases of the tooth root calculator for CalcSuiteTest (its fields are described
%   there). The meshes of the page converge on every tooth it draws, so the convergence is
%   driven by a tooth without a model; ToothFeaTest has its finding, on coarse meshes.

c.needs = 'pde';                                % without this toolbox no check is evaluated
c.findings = {
    struct('x1', 0.8), {'root_difference'}, 'finding', {'toothfea_difference'}
    struct('z1', 8, 'x1', -0.3), {'mesh_convergence'}, 'not_evaluated', {'toothfea_no_flank'}
    };
c.whole = {'z1', 'z2'};
c.modes = {};                                   % the gear selects no input
end
