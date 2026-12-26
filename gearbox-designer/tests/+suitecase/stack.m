function c = stack()
%STACK The cases of the tolerance stack calculator for CalcSuiteTest.
c.findings = {
    struct('lo_mm', 0.2), {'lower'}, 'finding', {'stack_low'}
    struct('hi_mm', 0.2), {'upper'}, 'finding', {'stack_high'}
    };
c.whole = {'z1', 'z2', 'nMC'};
c.modes = {'stack_template', 'stack_criterion', 'pair_type'};
end
