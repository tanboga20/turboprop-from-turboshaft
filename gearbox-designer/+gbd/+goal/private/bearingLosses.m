function P = bearingLosses(in, d, n, R, Fa, oil)
%BEARINGLOSSES What the two rollers and the QJ of a shaft of diameter d [mm] lose [W].
%   n is its speed [rpm], R the mean reaction of the rollers and Fa the axial force at the
%   design torque [N], oil a struct with nu [mm²/s] and share, the load as a share of the
%   design torque. gbd.calc.efficiency.bearingLoss with the factors and the mean diameters
%   gbd.calc.efficiency.designLosses takes. Inf where d is. With the field sized true it is the
%   least they lose with any diameter gbd.size.shafts can give the shaft.

[dm, bores] = means(in);
[~, k] = ismember(d, bores);
if isfield(oil, 'sized') && oil.sized       % the smallest rings of this shaft and of every thicker one
    dm = cummin(dm, 'reverse');
    k(k > 0) = max(k(k > 0) - thinner(d(k > 0), in), 1);
end
[roller, qj] = deal(NaN(size(k)));
roller(k > 0) = dm(k(k > 0), 1);
qj(k > 0) = dm(k(k > 0), 2);
[f0, f1] = gbd.calc.efficiency.bearingFactors();
one = @(d_m, P1, type) gbd.calc.efficiency.bearingLoss(d_m, n, oil.nu, P1, f0.(type), f1.(type)).P;
P = 2 * one(roller, oil.share .* R, 'roller') + one(qj, 1.5 * oil.share .* abs(Fa), 'QJ');
P(k == 0) = Inf;
end

function [dm, bores] = means(in)
% The mean diameters of a roller and a QJ for every diameter a shaft can take [mm].
persistent kept key
bores = in.shaft_d0_stage1 : in.shaft_step : in.shaft_d_max;
if ~isequal(key, bores)
    kept = [arrayfun(@(d) gbd.calc.efficiency.meanDiameter('roller', d), bores).', ...
        arrayfun(@(d) gbd.calc.efficiency.meanDiameter('QJ', d), bores).'];
    key = bores;
end
dm = kept;
end
