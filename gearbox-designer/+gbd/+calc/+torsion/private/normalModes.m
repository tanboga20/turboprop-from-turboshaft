function [Phi, w] = normalModes(M, K)
%NORMALMODES The modes of K φ = w² M φ for a diagonal M, lowest first.
%   [Phi, w] = normalModes(M, K) gives the mode shapes as columns with φ' M φ = 1 and the
%   angular frequencies w [rad/s] as a column (0 for a rigid motion).

d = 1 ./ sqrt(diag(M));
H = d .* K .* d';
[V, D] = eig((H + H') / 2);
[w2, order] = sort(diag(D));
w = sqrt(max(w2, 0));
Phi = d .* V(:, order);
end
