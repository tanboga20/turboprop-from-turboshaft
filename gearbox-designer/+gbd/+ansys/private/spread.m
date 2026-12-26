function P = spread(X, stress, apart)
%SPREAD Places at which the stress is read on another mesh than that of the app.
%   P = spread(X, stress, apart): at most 400 of the points X (3xN) that lie at least apart from each other, taken from
%   the highest stress down.

P = zeros(3, 0);
[~, order] = sort(stress, 'descend');
X = X(:, order);
while ~isempty(X) && size(P, 2) < 400
    P(:, end + 1) = X(:, 1); %#ok<AGROW>
    X = X(:, vecnorm(X - X(:, 1)) >= apart);
end
end
