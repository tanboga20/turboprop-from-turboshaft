function T = compare(id, hub)
%COMPARE The propellers NACA measured, calculated anew at the same power.
%   T = gbd.blade.compare(id, hub) for the points of data/blades/measured.csv of the blade form
%   id whose hub was 'open' or under a 'spinner'; T = gbd.blade.compare() for all of them. Points
%   with nearly no thrust or power (CT < 0.018, CP < 0.02) are left out: there the reading error
%   is as large as the value. So is a propeller whose blade form is not published (6623-A).
%   T: .id .hub .blades .beta75_deg the angle set in the test, .J .CT .CP .eta as measured, and
%   from gbd.blade.atPower at the measured power .CT_calc .eta_calc .beta_calc, NaN where the
%   calculated blade cannot take the power at any angle; .out the share of the thrust from
%   stations past the greatest lift of their section or outside its data, 1 where there is no
%   result; and .normal: true where the page would not warn of that share (gbd.blade.trusted).
%
%   A propeller in flight takes the power of the engine, so the thrust is compared at the same
%   power and not at the same angle. The result is stored in data/blades/compared.csv, which
%   the page shows (gbd.blade.accuracy); BladeTest calculates it anew.

D = gbd.blade.data();
X = D.measured;
on = X.CP >= 0.02 & X.CT >= 0.018 & ismember(X.id, D.forms.id);
if nargin > 0
    on = on & X.id == string(id) & X.hub == string(hub);
end
X = X(on, :);
n = height(X);
[CT_calc, eta_calc, beta_calc] = deal(nan(n, 1));
out = ones(n, 1);
for i = 1:n
    B = gbd.blade.form(X.id(i), X.D_m(i), X.blades(i));
    f = X.rpm(i) / 60;
    R = gbd.blade.atPower(B, struct('V', X.J(i) * f * X.D_m(i), 'rpm', X.rpm(i), 'rho', 1.225, ...
        'a', 340.3, 'mu', 1.79e-5, 'P', X.CP(i) * 1.225 * f^3 * X.D_m(i)^5));
    if R.found
        [CT_calc(i), eta_calc(i), beta_calc(i), out(i)] = deal(R.CT, R.eta, R.beta75, R.outShare);
    end
end
T = [X(:, {'id', 'hub', 'blades', 'beta75_deg', 'J', 'CT', 'CP'}), ...
    table(X.J .* X.CT ./ X.CP, 'VariableNames', {'eta'}), table(CT_calc, eta_calc, beta_calc), ...
    table(out, gbd.blade.trusted(out), 'VariableNames', {'out', 'normal'})];
end
