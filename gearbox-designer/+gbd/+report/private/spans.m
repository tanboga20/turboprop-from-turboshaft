function w = spans(a, phi)
%SPANS Where the ray at the angle phi runs inside the outline or the circles of a feature.
%   w = spans(a, phi): a the args of a pad or pocket, w rows [r from, r to] [mm].

w = zeros(0, 2);
if isfield(a, 'outline') && ~isempty(a.outline)
    q = pointsOf(a.outline) * [cos(phi), -sin(phi); sin(phi), cos(phi)];   % the ray on +x
    n = circshift(q, -1);
    on = (q(:, 2) > 0) ~= (n(:, 2) > 0);
    r = q(on, 1) - q(on, 2) .* (n(on, 1) - q(on, 1)) ./ (n(on, 2) - q(on, 2));
    r = sort(r(r > 0));
    if mod(numel(r), 2) == 1
        r = [0; r];
    end
    w = reshape(r, 2, []).';
else
    for c = a.circles.'
        along = c(1) * cos(phi) + c(2) * sin(phi);
        beside = -c(1) * sin(phi) + c(2) * cos(phi);
        if abs(beside) < c(3) / 2
            half = sqrt(c(3)^2 / 4 - beside^2);
            if along + half > 0
                w(end + 1, :) = [max(along - half, 0), along + half]; %#ok<AGROW>
            end
        end
    end
end
end
