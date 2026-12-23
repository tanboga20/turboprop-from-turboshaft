function T = draws(N, count)
%DRAWS The steady temperatures of a network with its coefficients picked at random.
%   T = gbd.therm.draws(N, count) for a network of gbd.therm.assemble or gbd.calc.thermal.network
%   solves it count times (1000) and gives a row of node temperatures [°C] each time. Every
%   coefficient of gbd.therm.coef is picked anew each time and for itself, evenly over the
%   logarithm between its low and its high end: an assumption of the app, since the documents
%   give the ends only. The heat of the parts stays as it is in N, but for the drag of the oil in
%   the ball bearings (gbd.therm.retune).
%   The numbers come from a stream of their own that starts afresh at every call. The same
%   network always gives the same rows, and the random numbers of MATLAB are left alone.
%   gbd.therm.corner has the bound: all coefficients at their worst ends at once.

if nargin < 2
    count = 1000;
end
C = gbd.therm.coef();
own = RandStream('mt19937ar', 'Seed', 1);
H = C.lo .* (C.hi ./ C.lo).^rand(own, height(C), count);
id = cellstr(C.id);
T = zeros(count, numel(N.id));
for k = 1:count
    T(k, :) = gbd.therm.solve(gbd.therm.retune(N, cell2struct(num2cell(H(:, k)), id, 1))).T.';
end
end
