function Q = outwards(P, R, r)
%OUTWARDS Points on the cylinder R moved straight along the blade's axis to other cylinders.
%   Q = gbd.flow.outwards(P, R, r) for the points P(i, j) = arc + 1i*z [m] on the cylinder of the
%   radius R [m], as gbd.flow.layers has them: Q(i, j, k) on the cylinder of the radius r(k).
%   Lines that move this way stay as far from each other as they are, to the last digit: a thin
%   cell between them does not taper.
y = R * sin(real(P) / R);
r = reshape(r, 1, 1, []);
Q = r .* asin(y ./ r) + 1i * imag(P);
end
