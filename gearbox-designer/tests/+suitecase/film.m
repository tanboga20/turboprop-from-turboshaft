function c = film()
%FILM The cases of the oil film and scuffing tool for CalcSuiteTest (its header describes the
%   fields): teeth so hot that the example pair scuffs; a film ratio the example does
%   not reach; a torque that breaks the flank from below its hardened layer; flanks too
%   rough and too slow for the film (micropitting).

F = 'finding';
c.findings = {
    struct('Tteeth_C', 200), {'contact'}, F, {'film_scuffing'}
    struct('lambda_min', 3), {'lambda'}, F, {'film_lambda'}
    struct('T1_Nm', 500), {'flank_fracture'}, F, {'film_fracture'}
    struct('Ra_um', 1.1, 'n1_rpm', 4000), {'micropitting'}, F, {'film_micropitting'}
    };
c.whole = {'z1', 'z2'};
c.modes = {};
end
