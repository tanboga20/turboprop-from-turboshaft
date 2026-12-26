function c = lube()
%LUBE The cases of the lubrication system calculator for CalcSuiteTest.

S = gbd.calc.lube.spec();
none = S.inputs(strcmp({S.inputs.id}, 'lube_heat')).default;
none.heat_W(:) = 0;
c.findings = {
    struct('ds_mm', 12), {'v_suction'}, 'finding', {'lube_v_suction'}
    struct('dp_mm', 5), {'v_pressure'}, 'finding', {'lube_v_pressure'}
    struct('dr_mm', 8), {'v_return'}, 'finding', {'lube_v_return'}
    struct('mair_kgs', 0.2), {'cooler'}, 'finding', {'lube_cooler'}
    };
c.modes = {};                                   % the oil selects no input
c.zero_load = {struct('lube_heat', none)};
end
