function c = torsion()
%TORSION The cases of the torsional dynamics tool for CalcSuiteTest (its header describes
%   the fields): three blades put the blade passing on the second mode of the default drive
%   train; a stop within 0.02 s; a torque step to three times the steady torque. The two
%   checks of the second method are driven without its toolboxes, by a missing backlash
%   (their findings: TorsionSimscapeTest).

c.findings = {
    struct('blades', 3), {'resonance'}, 'finding', {'torsion_resonance'}
    struct('tstop_s', 0.02), {'stop_torque'}, 'finding', {'torsion_stop'}
    struct('kstep', 3), {'step_factor'}, 'finding', {'torsion_step'}
    struct('compare', 'simscape', 'backlash_mm', NaN), {'simscape_difference', 'stop_backlash'}, ...
        'not_evaluated', {'calc_input_missing', 'calc_input_missing'}
    };
c.whole = {'blades'};
c.modes = {'compare'};                          % whose turbine it is selects no input
end
