function s = outerSteps(rz)
%OUTERSTEPS The outside of a turned part as a row of cylinders.
%   s = outerSteps(rz): rz the corners of the closed profile, rows [r z] [mm]; s has a row
%   [z0 z1 R] for each length of one radius, from the smallest z on. Chamfers and fillets
%   belong to the cylinder they sit on, whose corner they take away.

next = circshift(rz, -1);
z = uniquetol(rz(:, 2), 1e-9);
s = zeros(0, 3);
for k = 1:numel(z) - 1
    m = (z(k) + z(k + 1)) / 2;
    over = (rz(:, 2) - m) .* (next(:, 2) - m) < 0;
    r = rz(over, 1) + (m - rz(over, 2)) ./ (next(over, 2) - rz(over, 2)) .* (next(over, 1) - rz(over, 1));
    slope = abs(next(over, 1) - rz(over, 1)) > 1e-9;
    [R, i] = max(r);
    if slope(i)                            % a chamfer or a step of a fillet
        s(end + 1, :) = [z(k), z(k + 1), NaN]; %#ok<AGROW>
    else
        s(end + 1, :) = [z(k), z(k + 1), R]; %#ok<AGROW>
    end
end
% a slope goes to the smaller neighbour (fillet), at an end to the only one (chamfer)
known = find(~isnan(s(:, 3)));
for k = find(isnan(s(:, 3))).'
    before = known(find(known < k, 1, 'last'));
    after = known(find(known > k, 1));
    s(k, 3) = min([s(before, 3); s(after, 3)]);
end
k = 2;
while k <= size(s, 1)
    if abs(s(k, 3) - s(k - 1, 3)) < 1e-9
        s(k - 1, 2) = s(k, 2);
        s(k, :) = [];
    else
        k = k + 1;
    end
end
end
