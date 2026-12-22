function b = motionBody(part, role, h, centre, speed, r, pivot, orbit)
%MOTIONBODY One rotating body of the motion of a 3-D drawing.
%   b = motionBody(part, role, h, centre, speed, r) is a body that turns about its own
%   fixed axis at centre = [y z] (mm) with the angular speed speed (the input shaft +1),
%   its pitch radius r (mm, NaN for a body that is no gear); its graphics objects h, its
%   part id part and its role ('input', 'output' or '').
%   b = motionBody(part, role, h, centre, speed, r, pivot, orbit) is a body whose centre
%   also turns about pivot = [y z] at the angular speed orbit (a planet: its carrier's).
%   b has the fields of an element of the motion of the drawings (gbd.arch.catalog,
%   draw): part, role, h (a column), centre, pivot, speed, orbit and r.

if nargin < 7
    pivot = centre;
    orbit = 0;
end
b = struct('part', part, 'role', role, 'h', {h(:)}, 'centre', centre, 'pivot', pivot, ...
    'speed', speed, 'orbit', orbit, 'r', r);
end
