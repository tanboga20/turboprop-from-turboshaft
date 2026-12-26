function R = frameOf(z, x)
%FRAMEOF The turn that puts the Z axis of a part along z [x y z], and its X axis towards x.
%   R = frameOf(z, x) is 3x3 with the axes of the part as columns: x_assembly = R x_part + t.
%   Without x, or with an x along z, the X axis is any direction across z.

z = z(:) / norm(z);
if nargin < 2 || norm(cross(z, x(:))) < 1e-9 * max(norm(x), eps)
    e = eye(3);
    [~, k] = min(abs(z));
    x = e(:, k);
end
x = x(:) - (x(:).' * z) * z;
x = x / norm(x);
R = [x, cross(z, x), z];
end
