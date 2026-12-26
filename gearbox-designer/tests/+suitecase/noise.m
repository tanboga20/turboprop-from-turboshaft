function c = noise()
%NOISE The cases of the noise calculator for CalcSuiteTest.

S = gbd.calc.noise.spec();
mesh = S.inputs(strcmp({S.inputs.id}, 'nz_mesh')).default;
low = mesh;
low{1, {'z1', 'z2', 'beta_deg'}} = [5, 5, 45];              % eps_alpha 0.84; this row names no middle gear
c.findings = {
    struct('nz_mesh', low), {'eps'}, 'finding', {'noise_eps_low'}
    struct('nz_relief', 'own', 'nz_Ca_um', 300, 'nz_share', 5), {'contact'}, 'finding', {'noise_contact'}
    struct('nz_limit_dB', 90), {'level'}, 'finding', {'noise_level'}
    };
c.modes = {'nz_relief'};
c.zero_load = {struct('nz_share', 0)};
end
