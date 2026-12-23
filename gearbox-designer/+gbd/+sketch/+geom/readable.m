function a = readable(a)
%READABLE The direction of a text along a line, so that it is read from below or from the
%   right: a [deg] or the way back, above -90 and at most 90.
a = mod(a + 90, 180) - 90;
a(a <= -90 + 1e-9) = 90;
end
