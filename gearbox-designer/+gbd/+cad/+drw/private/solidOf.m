function S = solidOf(part, turn)
%SOLIDOF The planned features of a part as prisms and tubes, turned about its axis.
%   S = solidOf(part, turn): struct array in the order the features are built, each a step of
%   the solid between the heights z0 and z1 [mm]:
%     add    true for material that is added, false for a cut
%     rings  rows [r_in r_out], tubes about the axis
%     discs  rows [x y d], discs
%     path   a closed convex path [x y] of lines and arcs (gbd.cad.hullOutline)
%   of which one is filled. turn [deg] turns the part anticlockwise about Z first. A profile
%   of a feature 'Shaft' is taken as a stack of tubes: exact for the plates and hubs of a
%   carrier, whose profiles have no slopes. A rib (gbd.cad.part.gussetAt) is taken as wide as at
%   its wall and ends a little before its tip: right for a view along the axis, where its slope is
%   one face and the edge at the tip is seen. A section has to leave it out (inPlaneRibs).

S = struct('add', {}, 'z0', {}, 'z1', {}, 'rings', {}, 'discs', {}, 'path', {}, 'of', {});
for f = reshape(part.features, 1, [])
    a = f.args;
    switch f.type
        case 'Shaft'
            p = cat(3, a.profile.p);
            z = uniquetol(sort(reshape(p(:, 2, :), 1, [])), 1e-9);
            for k = 1:numel(z) - 1
                m = (z(k) + z(k + 1)) / 2;
                over = (p(1, 2, :) - m) .* (p(2, 2, :) - m) < 0;
                r = sort(reshape(p(1, 1, over) + (m - p(1, 2, over)) ./ (p(2, 2, over) - p(1, 2, over)) ...
                    .* (p(2, 1, over) - p(1, 1, over)), 1, []));
                S(end + 1) = step(true, z(k:k + 1), reshape(r, 2, []).', [], [], f.name); %#ok<AGROW>
            end
        case {'Pad', 'Pocket'}
            [discs, path] = deal([]);
            z = [a.z0 a.z1];
            if isfield(a, 'angle')
                path = gbd.cad.part.gussetAt(a, a.z(1));
                z = sort([a.z(1), a.z(2) - 1e-3 * diff(a.z)]);
            elseif isfield(a, 'outline') && ~isempty(a.outline)
                path = a.outline;
            end
            if isfield(a, 'circles') && ~isempty(a.circles)
                discs = a.circles;
            end
            S(end + 1) = turned(step(strcmp(f.type, 'Pad'), z, [], discs, path, f.name), turn); %#ok<AGROW>
        case 'CircPattern'
            for q = S(strcmp({S.of}, a.of))
                for k = 1:f.count - 1
                    S(end + 1) = turned(q, a.step * k); %#ok<AGROW>
                end
            end
    end
end
end

function s = step(add, z, rings, discs, path, of)
s = struct('add', add, 'z0', z(1), 'z1', z(2), 'rings', rings, 'discs', discs, 'path', path, 'of', of);
end

function s = turned(s, angle)
Q = [cosd(angle), sind(angle); -sind(angle), cosd(angle)];         % for points in rows
if ~isempty(s.discs)
    s.discs(:, 1:2) = s.discs(:, 1:2) * Q;
end
for k = 1:numel(s.path)
    s.path(k).p = s.path(k).p * Q;
    if strcmp(s.path(k).type, 'arc')
        s.path(k).c = reshape(s.path(k).c, 1, []) * Q;
    end
end
end
