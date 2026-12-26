function [K, C] = room(parts)
%ROOM The room an accessory gearbox takes beside the reducer, for the oil tubes that pass it.
%   [K, C] = gbd.cad.agb.room(parts): parts of the plan of the reducer with the box (gbd.cad.agb.plan
%   and gbd.cad.agb.rework). K is a struct array of upright prisms: part (its id), z0, z1 and
%   poly, the corners [x y] of its outline. Lengths in mm in the frame of the assembly.
%   They are the halves of the box, the accessories on it, step by step along their axis, and
%   the bosses of the reducer's housing that carry the box. The outline of a plate is taken as
%   its convex hull, so the true room is never larger.
%   C, rows [x y z0 z1 r], are the collars that carry the nose of the housing on to the box:
%   metal of the housing, which an oil drilling may cross and a tube may stand on.

K = struct('part', {}, 'z0', {}, 'z1', {}, 'poly', {});
C = zeros(0, 5);
a = 2 * pi * (0:35).' / 36;
round_ = [cos(a), sin(a)] / cos(pi / 36);                   % its sides touch the circle
for p = reshape(parts, 1, [])
    own = p.group == 6;
    if ~startsWith(p.id, 'agb_unit_') && ~strcmp(p.kind, 'housing')
        continue
    end
    for f = p.features
        if strcmp(f.name, 'AgbRing')
            C(end + 1, :) = [f.args.circles(1:2), f.args.z0, f.args.z1, f.args.circles(3) / 2]; %#ok<AGROW>
        elseif strcmp(f.type, 'Pad') && (own || startsWith(f.name, 'Agb'))
            if isfield(f.args, 'outline') && ~isempty(f.args.outline)
                add(p, outlineOf(f.args.outline), [f.args.z0, f.args.z1]);
            end
            if isfield(f.args, 'circles')
                for c = reshape(f.args.circles, [], 3).'
                    add(p, c(1:2).' + c(3) / 2 * round_, [f.args.z0, f.args.z1]);
                end
            end
        elseif own && strcmp(f.type, 'Shaft')
            q = cat(3, f.args.profile.p);                  % [r z] of both ends of every line
            [r, z] = deal(squeeze(q(:, 1, :)), squeeze(q(:, 2, :)));
            at = uniquetol(z(:), 1e-7, 'DataScale', 1);
            for k = 1:numel(at) - 1
                m = (at(k) + at(k + 1)) / 2;
                on = min(z, [], 1) < m & max(z, [], 1) > m;
                if any(on)
                    add(p, max(max(r(:, on))) * round_, at([k k + 1]).');
                end
            end
        end
    end
end

    function add(p, xy, z)
        for i = reshape(p.instances, 1, [])
            K(end + 1) = struct('part', p.id, 'z0', min(i.t(3) + i.R(3, 3) * z), 'z1', max(i.t(3) + i.R(3, 3) * z), ...
                'poly', hullOf(xy * i.R(1:2, 1:2).' + i.t(1:2))); %#ok<AGROW>
        end
    end
end

function xy = hullOf(xy)
k = convhull(xy(:, 1), xy(:, 2));
xy = xy(k(1:end - 1), :);
end

function xy = outlineOf(path)
% The corners of a closed outline, its arcs as sides that touch them, about 10° each.
xy = zeros(0, 2);
for s = reshape(path, 1, [])
    xy = [xy; s.p]; %#ok<AGROW>
    if strcmp(s.type, 'arc')
        v = s.p - s.c;
        w = atan2(v(:, 2), v(:, 1));
        sweep = mod((w(2) - w(1)) * (2 * s.ccw - 1), 2 * pi);
        n = max(1, ceil(sweep / (pi / 18)));
        t = w(1) + (2 * s.ccw - 1) * sweep * ((1:n).' - 0.5) / n;
        xy = [xy; s.c + norm(v(1, :)) / cos(sweep / n / 2) * [cos(t), sin(t)]]; %#ok<AGROW>
    end
end
end
