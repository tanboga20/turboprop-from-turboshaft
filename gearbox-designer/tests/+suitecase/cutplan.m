function c = cutplan()
%CUTPLAN The cases of the bar cutting plan for CalcSuiteTest.
S = gbd.calc.cutplan.spec();
gap = S.inputs(strcmp({S.inputs.id}, 'blanks')).default;
gap{:, :} = NaN;
gap{1:4, :} = [50 400 3; 50 280 3; 50 210 5; 50 80 3];     % five bars, the lower bound is four
c.findings = {
    struct('Lbar_mm', 1000), {'fit'}, 'finding', {'cutplan_too_long'}
    struct('Lbar_mm', 1000), {'minimum'}, 'not_evaluated', {'cutplan_too_long'}
    struct('Lbar_mm', 840, 'trim_mm', 0, 'kerf_mm', 0, 'blanks', gap), {'minimum'}, 'not_evaluated', {'cutplan_gap'}
    };
end
