function w = widthsOf(seg, r_lo, r_hi)
%WIDTHSOF The width of a revolved body along its axis, by radius.
%   w = widthsOf(seg, r_lo, r_hi): rows [r1 r2 w] [mm] of the profile seg (a path as
%   gbd.cad.profileArea takes it, arcs read as their chords) between the radii r_lo and r_hi.
%   Between two corners of the path the width is that at the middle.

p = cat(3, seg.p);
r = unique(round([reshape(p(:, 1, :), [], 1); r_lo; r_hi], 6));
r = r(r >= r_lo - 1e-6 & r <= r_hi + 1e-6);
w = zeros(0, 3);
a = squeeze(p(1, :, :));
b = squeeze(p(2, :, :));
for k = 1:numel(r) - 1
    m = (r(k) + r(k + 1)) / 2;
    on = (a(1, :) - m) .* (b(1, :) - m) < 0;
    z = sort(a(2, on) + (m - a(1, on)) ./ (b(1, on) - a(1, on)) .* (b(2, on) - a(2, on)));
    len = sum(z(2:2:end) - z(1:2:end));
    if len > 0
        w(end + 1, :) = [r(k), r(k + 1), len]; %#ok<AGROW>
    end
end
end
