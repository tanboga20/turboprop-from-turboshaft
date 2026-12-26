function [faces, holes] = turnedFaces(part)
%TURNEDFACES The cut faces of a turned part in the plane x = 0 through its axis.
%   [faces, holes] = turnedFaces(part): faces a cell of closed polygons [z y] [mm]: both halves
%   of the profile, the teeth left out (up to the root circle), the bolt holes of a flange that
%   lie in the plane cut out. holes are these holes, rows [z0 y0 z1 y1].

rz = profilePolygon(reshape(part.profile, 1, []));
G = part.gear;
if ~isempty(G)
    s = part.surfaces(strcmp({part.surfaces.type}, 'gear_teeth'));
    in = rz(:, 2) > s.z0 - 1e-6 & rz(:, 2) < s.z1 + 1e-6;
    if G.internal
        rz(in, 1) = max(rz(in, 1), G.df / 2);
    else
        rz(in, 1) = min(rz(in, 1), G.df / 2);
    end
end
holes = zeros(0, 4);
for f = part.features(strcmp({part.features.name}, 'PropellerHoles'))
    c = f.args.circles(abs(f.args.circles(:, 1)) < 1e-6, :);
    o = ones(size(c, 1), 1);
    holes = [holes; f.args.z0 * o, c(:, 2) - c(:, 3) / 2, f.args.z1 * o, c(:, 2) + c(:, 3) / 2]; %#ok<AGROW>
end
faces = {};
for side = [1 -1]
    faces = [faces, cutOut(fliplr(rz) .* [1 side], holes)]; %#ok<AGROW>
end
end
