function c = carrierfea()
%CARRIERFEA The cases of the planet carrier tool for CalcSuiteTest: a post wider than the
%   room, a carrier without a helix correction, one with twice of it and a mesh too coarse for the tilt.

c.needs = 'pde';                                % without this toolbox no check is evaluated
c.findings = {
    struct('post_w_mm', 60), {'post_fit'}, 'finding', {'carrierfea_wide'}
    struct('corr_um', 0), {'tilt_share'}, 'finding', {'carrierfea_share'}
    struct('corr_um', 60), {'part_load'}, 'finding', {'carrierfea_part'}
    struct('Hmax_mm', 200), {'mesh_convergence'}, 'finding', {'carrierfea_convergence'}
    };
c.whole = {'zs', 'zp', 'Np'};
end
