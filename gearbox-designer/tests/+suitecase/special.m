function c = special()
%SPECIAL The cases of the special cases tool for CalcSuiteTest (its header describes the fields):
%   each load case of the example gearbox driven to a finding by the number that decides it, and
%   the minutes without oil by a wish no gearbox meets.

F = 'finding';
c.findings = {
    struct('kprop', 5), {'prop_fault', 'prop_fault_ultimate'}, F, {'special_prop_fault', 'special_prop_fault_ultimate'}
    struct('Tscuff_C', 110), {'overtorque'}, F, {'special_overtorque'}
    struct('kover', 3, 'carriers', weak()), {'carrier_stress'}, F, {'special_carrier_stress'}
    struct('nover_pct', 300, 'rotors', heavy()), {'overspeed'}, F, {'special_overspeed'}
    struct('teeth', soft()), {'planet_out'}, F, {'special_planet_out'}
    struct('need_min', 240), {'oil_loss'}, F, {'special_oil_loss'}
    };
c.modes = {'brg_class'};
c.optional = {'carriers', 'joints'};     % a gearbox without a planetary stage, a shaft without a flange
end

function T = weak()
% The carrier of the example in a soft steel.
T = tableOf('carriers');
[T.Re(:), T.Rm(:)] = deal(100, 200);
end

function T = heavy()
T = tableOf('rotors');
T.Re(:) = 50;
end

function T = soft()
% Teeth that just carry the torque with all planets.
T = tableOf('teeth');
T.SF(:) = 1.05;
end

function T = tableOf(id)
S = gbd.calc.special.spec();
T = S.inputs(strcmp({S.inputs.id}, id)).default;
end
