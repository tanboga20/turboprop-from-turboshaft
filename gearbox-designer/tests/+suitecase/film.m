function c = film()
%FILM The cases of the oil film and scuffing tool for CalcSuiteTest (its header describes the
%   fields): teeth so hot that the example pair scuffs; a film ratio the example does
%   not reach.

F = 'finding';
c.findings = {
    struct('Tteeth_C', 200), {'contact'}, F, {'film_scuffing'}
    struct('lambda_min', 3), {'lambda'}, F, {'film_lambda'}
    };
c.whole = {'z1', 'z2'};
c.modes = {};
end
