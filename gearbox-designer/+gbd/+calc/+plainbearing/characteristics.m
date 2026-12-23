function K = characteristics(BD)
%CHARACTERISTICS The characteristics of a full journal bearing of one relative width.
%   K = gbd.calc.plainbearing.characteristics(BD) solves the Reynolds equation
%   (gbd.calc.plainbearing.reynolds, its default grid) of the 360° bearing of relative
%   width BD = B/D at the relative eccentricities
%     0.05, 0.10, ..., 0.90, 0.925, 0.95, 0.97, 0.98
%   and returns them as a struct with the fields
%     BD        the relative width solved, BD rounded to 1e-6
%     eps       the eccentricities (1 x 22)
%     So, beta_deg, fpsi, Q3, iterations   the results of reynolds at each of them
%   The tables are kept for the MATLAB session, one per BD rounded to 1e-6: the first
%   call for a relative width solves it (about a second), later calls return it.
%   The calculator finds the eccentricity of a Sommerfeld number by pchip on log(So);
%   a Sommerfeld number above the last one (eps above 0.98) has no eccentricity here.

persistent kept
if isempty(kept)
    kept = containers.Map('KeyType', 'char', 'ValueType', 'any');
end
key = sprintf('%d', round(BD * 1e6));
if isKey(kept, key)
    K = kept(key);
    return
end
BD = round(BD * 1e6) / 1e6;
e = [0.05:0.05:0.90, 0.925, 0.95, 0.97, 0.98];
n = numel(e);
K = struct('BD', BD, 'eps', e, 'So', zeros(1, n), 'beta_deg', zeros(1, n), ...
    'fpsi', zeros(1, n), 'Q3', zeros(1, n), 'iterations', zeros(1, n));
for k = 1:n
    R = gbd.calc.plainbearing.reynolds(e(k), BD);
    K.So(k) = R.So;
    K.beta_deg(k) = R.beta_deg;
    K.fpsi(k) = R.fpsi;
    K.Q3(k) = R.Q3;
    K.iterations(k) = R.iterations;
end
kept(key) = K;
end
