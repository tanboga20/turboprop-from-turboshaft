function c = film()
%FILM The cases of the oil film and scuffing tool for CalcSuiteTest (its header describes the
%   fields): a limit below the index of the example pair; a load at which the test gears
%   scuffed, at a speed within the tests; a film ratio the example does not reach.

F = 'finding';
c.findings = {
    struct('Tindex_C', 100), {'index'}, F, {'film_scoring'}
    struct('T1_Nm', 1200, 'Tindex_C', 400), {'energy'}, F, {'film_energy'}
    struct('lambda_min', 3), {'lambda'}, F, {'film_lambda'}
    };
c.whole = {'z1', 'z2'};
c.modes = {};
end
