function F = partSections(part, at, x)
%PARTSECTIONS What a plane along the axis cuts from a part at its place in the assembly.
%   F = partSections(part, at, x): at the place [x y z] of an instance [mm], the plane at the
%   distance x beside the output axis, seen towards +x. A struct array, one element for each
%   piece, in the coordinates [z y] of the assembly:
%     face    a closed polygon, hatched; [] for lines alone
%     lines   rows [h1 v1 h2 v2]: the edges of the piece
%     teeth   true for the teeth of a gear, which are not hatched
%   A turned part (part.profile) cut through its axis has its exact profile; beside it, and for
%   the plates and walls of the other parts, the section is made of rectangles; their oil holes
%   are left out. A rib in the plane gives its free edge alone (inPlaneRibs). A part of other shapes gives no element. What lies behind the plane is
%   not drawn.

F = struct('face', {}, 'lines', {}, 'teeth', {});
beside = at(1) - x;
if ~isempty(part.profile) && ~any(strcmp(part.kind, {'carrier', 'housing'}))
    if abs(beside) < 1e-6
        exact();
    else
        chords();
    end
elseif any(ismember({part.features.type}, {'Shaft', 'Pad'}))
    solid = solidOf(part, 0);
    solid = asideOf(solid(~startsWith({solid.of}, 'Rib_')), -beside);
    if beside ~= 0 && any(~cellfun(@isempty, {solid.rings}))
        return
    end
    [edges, cells] = axialCut(solid, true);
    for q = cells.'
        piece(q([1 3 3 1]), q([2 2 4 4]), zeros(0, 4), false);
    end
    if ~isempty(F)
        if beside == 0
            edges = [edges; inPlaneRibs(part)];
        end
        F(1).lines = edges + at([3 2 3 2]);
    end
end

    function piece(h, v, lines, teeth)
        F(end + 1) = struct('face', [h(:) + at(3), v(:) + at(2)], 'lines', lines, 'teeth', teeth);
    end

    function exact()
        % the cut faces; the teeth are pieces of their own
        [faces, holes] = turnedFaces(part);
        for k = 1:numel(faces)
            q = faces{k};
            next = circshift(q, -1);
            on = abs(q(:, 2)) > 1e-9 | abs(next(:, 2)) > 1e-9;       % not the axis of a solid part
            piece(q(:, 1), q(:, 2), [q(on, :), next(on, :)] + at([3 2 3 2]), false);
        end
        for q = holes.'
            F(1).lines = [F(1).lines; q([1 2 1 4]).' + at([3 2 3 2]); q([3 2 3 4]).' + at([3 2 3 2])];
        end
        G = part.gear;
        if isempty(G)
            return
        end
        s = part.surfaces(strcmp({part.surfaces.type}, 'gear_teeth'));
        for r = [G.df, G.da; -G.df, -G.da].' / 2
            box = [s.z0 r(1) s.z0 r(2); s.z0 r(2) s.z1 r(2); s.z1 r(2) s.z1 r(1)];
            piece([s.z0 s.z1 s.z1 s.z0], r([1 1 2 2]), box + at([3 2 3 2]), true);
        end
    end

    function chords()
        % the tubes of the part cut at the distance from its axis
        for t = tubesOf(part.profile).'
            if t(4) <= abs(beside)
                continue
            end
            hi = sqrt(t(4)^2 - beside^2);
            lo = sqrt(max(0, t(3)^2 - beside^2));
            for side = [1 -1]
                v = side * [lo hi];
                box = [t(1) v(1) t(1) v(2); t(1) v(2) t(2) v(2); t(2) v(2) t(2) v(1); t(1) v(1) t(2) v(1)];
                if lo == 0
                    box = box(1:3, :);
                end
                piece(t([1 2 2 1]), v([1 1 2 2]), box + at([3 2 3 2]), false);
            end
        end
    end
end

function T = tubesOf(profile)
% A profile as tubes, rows [z0 z1 r_in r_out].
p = cat(3, profile.p);
z = uniquetol(sort(reshape(p(:, 2, :), 1, [])), 1e-9);
T = zeros(0, 4);
for k = 1:numel(z) - 1
    m = (z(k) + z(k + 1)) / 2;
    over = (p(1, 2, :) - m) .* (p(2, 2, :) - m) < 0;
    r = sort(reshape(p(1, 1, over) + (m - p(1, 2, over)) ./ (p(2, 2, over) - p(1, 2, over)) ...
        .* (p(2, 1, over) - p(1, 1, over)), 1, []));
    if isscalar(r)
        r = [0 r]; %#ok<AGROW>
    end
    T(end + 1, :) = [z(k:k + 1), r(1), r(end)]; %#ok<AGROW>
end
k = 2;
while k <= size(T, 1)                      % neighbours of one size are one tube
    if all(abs(T(k, 3:4) - T(k - 1, 3:4)) < 1e-9)
        T(k - 1, 2) = T(k, 2);
        T(k, :) = [];
    else
        k = k + 1;
    end
end
end
