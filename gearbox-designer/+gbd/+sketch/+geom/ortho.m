function q = ortho(from, p)
%ORTHO The point p moved onto the horizontal or vertical line through from, whichever is
%   nearer. q = gbd.sketch.geom.ortho(from, p), points [x y].
q = [p(1), from(2)];
if abs(p(2) - from(2)) > abs(p(1) - from(1))
    q = [from(1), p(2)];
end
end
