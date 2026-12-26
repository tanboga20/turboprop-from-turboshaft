function c = thermal()
%THERMAL The cases of the temperature tool for CalcSuiteTest (its header describes the fields):
%   each check of the example gearbox driven by the one input that decides it. The heat
%   balance of a network that can be solved is never off, so its case is a table with a gap.

S = gbd.calc.thermal.spec();
d = gbd.calc.defaults(S);
thick = d.pairs;                                % teeth without a gap for the expansion
thick{:, {'Es1_um', 'Es2_um'}} = 20;
loose = d.bearings;                             % rings that only just hold when cold
loose{:, {'Ilo_um', 'Ihi_um'}} = loose{:, {'Ilo_um', 'Ihi_um'}} - 60;
gap = d.nodes;
gap.C_JK(3) = NaN;
F = 'finding';
c.findings = {
    struct('brg_class', 'CN'), {'play'}, F, {'thermal_play'}
    struct('pairs', thick), {'backlash'}, F, {'thermal_backlash'}
    struct('bearings', loose), {'inner_fit'}, F, {'thermal_inner_fit'}
    struct('liner_mm', 0, 'ring_held', 'no'), {'outer_fit'}, F, {'thermal_outer_fit'}
    struct('liner_pm', 0.1), {'liner'}, F, {'thermal_liner'}
    struct('room_mm', 0.05), {'float'}, F, {'thermal_float'}
    struct('Tgear_C', 80), {'gear_temper'}, F, {'thermal_gear_temper'}
    struct('Tbrg_C', 80), {'bearing_temp'}, F, {'thermal_bearing_temp'}
    struct('Tcase_C', 60), {'housing_age'}, F, {'thermal_housing_age'}
    struct('Toil_C', 60), {'oil_limit'}, F, {'thermal_oil_limit'}
    struct('Tscuff_C', 80), {'scuffing'}, F, {'thermal_scuffing'}
    struct('nodes', gap), {'balance'}, 'not_evaluated', {'thermal_fault_row'}
    };
c.modes = {'ring_held'};                        % the classes and the oil select no input
end
