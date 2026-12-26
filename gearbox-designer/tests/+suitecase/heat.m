function c = heat()
%HEAT The cases of the heat treatment calculator for CalcSuiteTest.

c.findings = {
    struct('dlo_mm', 0.3), {'depth_low'}, 'finding', {'heat_thin'}
    struct('dhi_mm', 0.8), {'depth_high'}, 'finding', {'heat_thick'}
    struct('p0_MPa', 5000, 'R_mm', 20), {'depth_load'}, 'finding', {'heat_load'}
    struct('san_mm', 0.5), {'tip_through'}, 'finding', {'heat_tip'}
    struct('surf_HV', 500, 'core_HRC', 25), {'surface_hardness', 'core_hardness'}, 'finding', {'heat_surface', 'heat_core'}
    struct('heat_process', 'nitride', 'dlo_mm', 0.05, 'dhi_mm', 0.9), {'depth_low', 'depth_high'}, 'finding', ...
        {'heat_thin', 'heat_thick'}
    };
c.modes = {'heat_process'};                     % the quality selects no input
end
