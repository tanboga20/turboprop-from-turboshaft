function s = innerSteps(rz)
%INNERSTEPS The bores of a turned part as a row of cylinders.
%   s = innerSteps(rz): rz the corners of the closed profile, rows [r z] [mm]; s has a row
%   [z0 z1 R] for each length of one radius, from the smallest z on, R 0 where the part is
%   solid. A chamfer or fillet belongs to the wider neighbour.

s = outerSteps([-rz(:, 1), rz(:, 2)]);
s(:, 3) = -s(:, 3);
s(abs(s(:, 3)) < 1e-9, 3) = 0;
end
