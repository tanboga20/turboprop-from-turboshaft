function F = partMesh(p)
%PARTMESH The surfaces of a planned part for a picture, not for a measurement.
%   F = gbd.cad.partMesh(p), p a part of the plan, is a struct array of patches with vertices
%   (nx3, mm, in the frame of the part) and faces (rows of corners, filled up with NaN), made
%   of the features that add material: a turned body in steps of 10°, a plate with its edge
%   and, but for a housing, its two faces, a bar or a tube with 12 sides
%   along its line, a post with its fillets, a propeller blade between its sections. Pockets, holes and tooth spaces are left out: a gear shows as a cylinder of its tip diameter, a housing as its open walls, through which
%   the parts inside are seen.

STEPS = 36;
F = struct('vertices', {}, 'faces', {});
list = listOf(p.features);
for k = 1:numel(list)
    f = list{k};
    if ~strcmp(f.body, 'PartBody')
        continue
    end
    if strcmp(f.type, 'Shaft')
        rz = corners(listOf(f.args.profile), 30);
        a = 2 * pi * (0:STEPS - 1).' / STEPS;
        n = size(rz, 1);
        V = [reshape(cos(a) * rz(:, 1).', [], 1), reshape(sin(a) * rz(:, 1).', [], 1), repelem(rz(:, 2), STEPS)];
        next = [2:STEPS, 1].';
        Q = zeros(0, 4);
        for j = 1:n
            m = mod(j, n) + 1;
            if max(rz([j m], 1)) < 1e-9
                continue                   % along the axis
            end
            i = (1:STEPS).';
            Q = [Q; (j - 1) * STEPS + [i, next], (m - 1) * STEPS + [next, i]]; %#ok<AGROW>
        end
        F(end + 1) = struct('vertices', V, 'faces', Q); %#ok<AGROW>
    elseif strcmp(f.type, 'Pad')
        rings = {};
        if isfield(f.args, 'outline') && ~isempty(f.args.outline)
            rings{1} = corners(listOf(f.args.outline), 15);
        end
        if isfield(f.args, 'circles') && ~isempty(f.args.circles)
            a = 2 * pi * (0:STEPS - 1).' / STEPS;
            for c = reshape(f.args.circles, [], 3).'
                rings{end + 1} = c(1:2).' + c(3) / 2 * [cos(a), sin(a)]; %#ok<AGROW>
            end
        end
        turns = turnsOf(f.name, list);
        for r = rings
            for t = turns
                xy = r{1} * [cos(t), sin(t); -sin(t), cos(t)];
                n = size(xy, 1);
                i = (1:n).';
                m = [2:n, 1].';
                wall = [i, m, m + n, i + n];
                V = [xy, repmat(f.args.z0, n, 1); xy, repmat(f.args.z1, n, 1)];
                F(end + 1) = struct('vertices', V, 'faces', wall); %#ok<AGROW>
                if ~strcmp(p.kind, 'housing')
                    F(end + 1) = struct('vertices', V, 'faces', [1:n; n + (1:n)]); %#ok<AGROW>
                end
            end
        end
    elseif strcmp(f.type, 'Fillet')
        tz = corners(listOf(f.args.sketch), 15);
        n = size(tz, 1);
        i = (1:n).';
        m = [2:n, 1].';
        for t = deg2rad(f.args.angle_deg) + turnsOf(f.name, list)
            V = zeros(0, 3);
            for r = [f.args.r0, f.args.r1]
                V = [V; r * cos(t) - tz(:, 1) * sin(t), r * sin(t) + tz(:, 1) * cos(t), tz(:, 2)]; %#ok<AGROW>
            end
            F(end + 1) = struct('vertices', V, 'faces', [i, m, m + n, i + n]); %#ok<AGROW>
            F(end + 1) = struct('vertices', V, 'faces', [1:n; n + (1:n)]); %#ok<AGROW>
        end
    elseif isfield(f.args, 'sections')
        q = reshape(f.args.sections, 1, []);
        n = size(q(1).points, 1);
        V = zeros(0, 3);
        for s = q
            V = [V; s.points, repmat(s.z, n, 1)]; %#ok<AGROW>
        end
        i = (1:n).' + n * (0:numel(q) - 2);
        m = [2:n, 1].' + n * (0:numel(q) - 2);
        F(end + 1) = struct('vertices', V, 'faces', [i(:), m(:), m(:) + n, i(:) + n]); %#ok<AGROW>
        F(end + 1) = struct('vertices', V, 'faces', [1:n; n * (numel(q) - 1) + (1:n)]); %#ok<AGROW>
    elseif any(strcmp(f.type, {'Rod', 'Rib'}))
        if strcmp(f.type, 'Rod')
            at = [reshape(f.args.from, 1, 3); reshape(f.args.to, 1, 3)];
            way = repmat(diff(at), 2, 1);
        else
            [at, way] = alongPath(reshape(f.args.path, [], 3), f.args.r, 15);
        end
        a = 2 * pi * (0:11) / 12;
        n = size(at, 1);
        v = zeros(12 * n, 3);
        x = null(way(1, :));
        x = x(:, 1).';
        for j = 1:n                        % a ring across each point, not turned against the last
            u = way(j, :) / norm(way(j, :));
            x = x - (x * u.') * u;
            x = x / norm(x);
            v(12 * j - 11:12 * j, :) = at(j, :) + f.args.d / 2 * (cos(a).' * x + sin(a).' * cross(u, x));
        end
        i = (1:12).' + 12 * (0:n - 2);
        m = [2:12, 1].' + 12 * (0:n - 2);
        F(end + 1) = struct('vertices', v, 'faces', [i(:), m(:), m(:) + 12, i(:) + 12]); %#ok<AGROW>
    end
end
end

function turns = turnsOf(name, list)
% The angles [rad] at which a feature stands: itself and those of its pattern.
turns = 0;
for k = 1:numel(list)
    if strcmp(list{k}.type, 'CircPattern') && strcmp(list{k}.args.of, name)
        turns = 2 * pi * (0:list{k}.count - 1) / list{k}.count;
    end
end
end

function p = corners(lines, step)
% The corners of a closed path, its arcs in steps of about step degrees.
p = zeros(0, 2);
for k = 1:numel(lines)
    e = lines{k};
    p(end + 1, :) = e.p(1, :); %#ok<AGROW>
    if strcmp(e.type, 'arc')
        c = reshape(e.c, 1, []);
        v = e.p - c;
        a = atan2(v(:, 2), v(:, 1));
        sweep = mod(a(2) - a(1), 2 * pi);
        if sweep < 1e-9
            sweep = 2 * pi;
        end
        if ~e.ccw
            sweep = sweep - 2 * pi * (sweep < 2 * pi);
        end
        n = max(2, ceil(abs(rad2deg(sweep)) / step));
        t = a(1) + sweep * (1:n - 1).' / n;
        p = [p; c + hypot(v(1, 1), v(1, 2)) * [cos(t), sin(t)]]; %#ok<AGROW>
    end
end
end
