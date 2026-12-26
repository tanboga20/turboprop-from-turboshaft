function [lo, hi] = influence(r, W, at, ids, K)
%INFLUENCE What each heat transfer coefficient changes in the results of a march over time.
%   [lo, hi] = gbd.therm.influence(r, W, at, ids, K)
%     r     the march: t [s], T [°C] (a row per time, a column per node) and steps, the network
%           of each step (gbd.therm.march with a tolerance)
%     W     the results, sums of temperatures: a column of weights per result, a row per node
%     at    the row of r.T at which each result is read
%     ids   the coefficients, a cellstr
%     K     the coefficients of the march, a struct: those that are not of gbd.therm.coef().mid
%   lo and hi, a row per coefficient and a column per result: the change of the result when that
%   coefficient alone goes to the low or the high end of its range.
%   A march for each coefficient would say the same and take as many marches. Here the steps are
%   walked through once, backwards (the adjoint of the backward Euler method): how much a watt in
%   each node at each time would move the result, times the watts that the coefficient moves there.
%   The oil flow and the losses stay those of the march, so the numbers are estimates: use them
%   to choose the coefficients of a bad case, and march that.

c = gbd.therm.coef();
names = cellstr(c.id);
mid = c.mid;
for f = reshape(fieldnames(K), 1, [])
    mid(strcmp(names, f{1})) = K.(f{1});
end
[~, rows] = ismember(ids, names);
n = numel(rows);
H = repmat(mid, 1, 2 * n + 1);              % the march, each low end, each high end
H(sub2ind(size(H), rows(:).', 2:n + 1)) = c.lo(rows);
H(sub2ind(size(H), rows(:).', n + 2:2 * n + 1)) = c.hi(rows);
drag = H(strcmp(names, 'ball_drag'), 2:end) - H(strcmp(names, 'ball_drag'), 1);

P = patternOf(r.steps{max(at)});
[used, ~] = find(P);
used = unique(used);
P = P(used, :).';                           % only the places of the matrix that are filled
[row, column] = ind2sub(size(W, 1) * [1 1], used);
D = zeros(size(W, 2), 2 * n);
y = zeros(size(W));                         % what a kelvin at the end of the step moves the result
for k = max(at):-1:2
    y(:, at == k) = W(:, at == k);
    N = r.steps{k};
    x = r.T(k, :).';
    free = isnan(N.T);
    if isfield(N, 'most')
        free = free & x < N.most;
    end
    C = N.C(free) / (r.t(k) - r.t(k - 1));
    M = systemOf(N);
    A = -M(free, free).';
    A(1:numel(C) + 1:end) = A(1:numel(C) + 1:end) + C.';
    q = zeros(size(W));                     % what a watt during the step moves it
    q(free, :) = A \ y(free, :);
    X = variants(N, H);
    D = D + (P * (q(row, :) .* x(column))).' * (X(:, 2:end) - X(:, 1)) + q.' * N.drag * drag;
    y = zeros(size(W));
    y(free, :) = C .* q(free, :);
end
lo = D(:, 1:n).';
hi = D(:, n + 1:end).';
end
