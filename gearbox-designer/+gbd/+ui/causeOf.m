function cause = causeOf(zeroLoad)
%CAUSEOF The cause an infinite value of a calculation is read with.
%   cause = gbd.ui.causeOf(zeroLoad) is 'zero_load' when zeroLoad is true (the load of
%   the calculation is zero: its out.zero_load) and 'unbounded' otherwise. The one place
%   that maps the zero load to its cause: the checks' reasons (gbd.calc.shared.limitCheck,
%   gbd.ui.notEvaluated) and the values the pages show (gbd.ui.valueText,
%   gbd.tools.CalcPage, gbd.tools.CheckTable) take it from here, from the same flag.

cause = 'unbounded';
if isscalar(zeroLoad) && zeroLoad
    cause = 'zero_load';
end
end
