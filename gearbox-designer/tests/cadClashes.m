function C = cadClashes(P)
%CADCLASHES The pairs of parts of a part plan that run into each other.
%   C = cadClashes(P): P of gbd.cad.partPlan. The assembly is cut between every two heights
%   at which a feature of an instance starts or ends, and every two sections (cadSection)
%   that lie in one another are listed: a struct array with a and b (instance names), z [mm]
%   and area [mm²]. Parts that touch are no clash: the mean depth of the common area, twice
%   the area over its perimeter, has to be more than 0.01 mm. That lies above what the
%   polygons of two equal circles or of two flanks in contact show.
%
%   Shared helper of the tests (not a test itself).

DEPTH = 0.01;
C = struct('a', {}, 'b', {}, 'z', {}, 'area', {});
K = numel(P.parts);
breaks = cell(1, K);
inst = zeros(0, 3);                         % part, instance, z of its frame
for k = 1:K
    breaks{k} = heights(P.parts(k));
    for j = 1:numel(P.parts(k).instances)
        inst(end + 1, :) = [k, j, P.parts(k).instances(j).t(3)]; %#ok<AGROW>
    end
end
z = [];
for i = 1:size(inst, 1)
    z = [z, breaks{inst(i, 1)} + inst(i, 3)]; %#ok<AGROW>
end
z = uniquetol(sort(z), 1e-7, 'DataScale', 1);
kept = containers.Map();
for n = 1:numel(z) - 1
    at = (z(n) + z(n + 1)) / 2;
    [S, name, box] = deal(cell(1, 0), cell(1, 0), zeros(0, 4));
    for i = 1:size(inst, 1)
        p = P.parts(inst(i, 1));
        own = at - inst(i, 3);
        if own <= breaks{inst(i, 1)}(1) || own >= breaks{inst(i, 1)}(end)
            continue
        end
        key = sprintf('%d %d', inst(i, 1), find(breaks{inst(i, 1)} < own, 1, 'last'));
        if any(strcmp({p.features.type}, 'CloseSurface')) || sloped(p, own)
            key = sprintf('%d %.6f', inst(i, 1), own);         % the section changes with z
        end
        if ~isKey(kept, key)
            kept(key) = cadSection(p, own);
        end
        s = kept(key);
        if s.NumRegions == 0
            continue
        end
        q = p.instances(inst(i, 2));
        S{end + 1} = translate(rotate(s, q.phase), q.t(1:2)); %#ok<AGROW>
        name{end + 1} = q.name; %#ok<AGROW>
        [bx, by] = boundingbox(S{end});
        box(end + 1, :) = [bx, by]; %#ok<AGROW>
    end
    for i = 1:numel(S) - 1
        for j = i + 1:numel(S)
            if box(i, 1) >= box(j, 2) || box(j, 1) >= box(i, 2) || box(i, 3) >= box(j, 4) || box(j, 3) >= box(i, 4)
                continue
            end
            both = intersect(S{i}, S{j});
            A = area(both);
            if A > 0 && 2 * A / perimeter(both) > DEPTH
                C(end + 1) = struct('a', name{i}, 'b', name{j}, 'z', at, 'area', A); %#ok<AGROW>
            end
        end
    end
end
end

function tf = sloped(p, z)
% Whether a chamfer or a fillet of the part passes the height z.
tf = false;
for f = p.features
    if isfield(f.args, 'angle')                            % a gusset
        tf = tf || f.args.z0 < z && f.args.z1 > z;
    elseif isfield(f.args, 'profile')
        q = cat(3, f.args.profile.p);
        on = min(q(:, 2, :)) < z & max(q(:, 2, :)) > z;
        tf = tf || any(on & abs(diff(q(:, 1, :))) > 1e-9);
    end
end
end

function z = heights(p)
% The heights at which the section of a part changes, rising.
z = [];
for f = p.features
    if isfield(f.args, 'profile')
        q = cat(1, f.args.profile.p);
        z = [z, q(:, 2).']; %#ok<AGROW>
    elseif isfield(f.args, 'z0')
        z = [z, f.args.z0, f.args.z1]; %#ok<AGROW>
    end
end
z = uniquetol(sort(z), 1e-7, 'DataScale', 1);
end
