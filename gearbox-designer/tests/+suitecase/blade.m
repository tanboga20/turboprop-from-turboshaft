function c = blade()
%BLADE The cases of the propeller blade calculator for CalcSuiteTest.

c.findings = {
    struct('bl_way', 'clark', 'bl_blades', 3, 'bl_D_m', 1.8, 'bl_to_P', 3000), {'power'}, 'finding', {'blade_power'}
    struct('bl_blades', 2, 'bl_D_m', 1.8, 'bl_to_P', 1500), {'width'}, 'finding', {'blade_width'}
    struct('bl_M_max', 0.6), {'tip'}, 'finding', {'blade_tip'}
    struct('bl_n_rpm', 2600, 'bl_M_max', 1), {'stress'}, 'finding', {'blade_stress'}
    struct('bl_m_kg', 20000, 'bl_LD', 8), {'thrust'}, 'finding', {'blade_thrust'}
    };
c.modes = {'bl_way', 'bl_use', 'bl_material', 'bl_family'};
c.more_modes = {struct('bl_way', 'clark', 'bl_use', 'mixed', 'bl_up_V', 250, 'bl_lo_V', 300, 'bl_lo_P', 300, ...
    'bl_LD', 14, 'bl_span_m', 16, 'bl_climb_ms', 5)};      % climb, loiter and aircraft are open in the default
c.whole = {'bl_blades', 'bl_engines'};
c.whole_set = struct('bl_LD', 14);
c.zero_load = {};
end
