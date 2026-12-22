function c = efficiency()
%EFFICIENCY The cases of the efficiency and heat calculator for CalcSuiteTest.

S = gbd.calc.efficiency.spec();
mesh = S.inputs(strcmp({S.inputs.id}, 'eff_mesh')).default;
low = mesh;
low{2, {'z1', 'z2', 'beta_deg'}} = [5, 5, 45];              % eps_alpha 0.84
high = mesh;
high{3, {'z1', 'z2'}} = [30, 36];                           % eps_alpha 2.34
c.findings = {
    struct('fT_pct', 0.1), {'losses'}, 'finding', {'efficiency_loss_high'}
    struct('eff_mesh', low), {'eps_min'}, 'finding', {'efficiency_eps_low'}
    struct('eff_mesh', high), {'eps_max'}, 'finding', {'efficiency_eps_high'}
    };
c.zero_load = {struct('P_kW', 0), struct('fT_pct', 0)};
end
