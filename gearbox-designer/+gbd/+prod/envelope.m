function E = envelope(part)
%ENVELOPE The cylinder a part fits in, from its planned geometry.
%   E = gbd.prod.envelope(part) for a gbd.cad.newPart: D the outer diameter, L the length
%   along the axis and d the diameter of the bore [mm]. A part with a profile (gear, ring,
%   shaft, pin, bearing) gives them from it; d is its smallest diameter, 0 for a solid
%   part. A carrier or housing gives them from its solid features: D is the larger side of
%   the box around them across the axis and d is 0. A tube of the oil system has its own
%   diameters and its length along the bends. A block without features has its length, and D is
%   the larger of its width and its height. A part without any of these (gbd.prod.manualPart)
%   has the parameters D and L.
%   Error gbd:prod:envelope for a part without any of the three.

if ~isempty(part.profile)
    [r, z] = reach(part.profile);
    E = struct('D', 2 * r(2), 'L', diff(z), 'd', 2 * r(1));
    return
end
if strcmp(part.kind, 'tube')
    of = @(id) part.params(strcmp({part.params.name}, id)).value;
    E = struct('D', of('D'), 'L', of('length'), 'd', of('bore'));
    return
end
x = zeros(0, 2);                           % the ends across the axis, in x and in y
y = zeros(0, 2);
z = zeros(0, 2);
for f = reshape(part.features, 1, [])
    a = f.args;
    if strcmp(f.type, 'Shaft')
        [r, z(end + 1, :)] = reach(a.profile); %#ok<AGROW>
        x(end + 1, :) = [-1 1] * r(2); %#ok<AGROW>
        y(end + 1, :) = [-1 1] * r(2); %#ok<AGROW>
    elseif strcmp(f.type, 'Pad')
        z(end + 1, :) = [a.z0 a.z1]; %#ok<AGROW>
        if isfield(a, 'outline') && ~isempty(a.outline)
            [x(end + 1, :), y(end + 1, :)] = reach(a.outline); %#ok<AGROW>
        else
            for c = a.circles.'
                x(end + 1, :) = c(1) + [-1 1] * c(3) / 2; %#ok<AGROW>
                y(end + 1, :) = c(2) + [-1 1] * c(3) / 2; %#ok<AGROW>
            end
        end
    end
end
if isempty(z)
    P = part.params;
    if all(ismember({'length', 'width', 'height'}, {P.name}))
        x = cellfun(@(id) P(strcmp({P.name}, id)).value, {'length', 'width', 'height'});
        E = struct('D', max(x(2:3)), 'L', x(1), 'd', 0);
        return
    end
    if ~all(ismember({'D', 'L'}, {P.name}))
        error('gbd:prod:envelope', 'The part %s has no geometry to take its size from.', part.id);
    end
    E = struct('D', P(strcmp({P.name}, 'D')).value, 'L', P(strcmp({P.name}, 'L')).value, 'd', 0);
    return
end
E = struct('D', max(max(x(:, 2)) - min(x(:, 1)), max(y(:, 2)) - min(y(:, 1))), ...
    'L', max(z(:, 2)) - min(z(:, 1)), 'd', 0);
end

function [a, b] = reach(seg)
% The smallest and largest first and second coordinate of a path of lines and arcs.
P = cat(1, seg.p);
for s = reshape(seg(strcmp({seg.type}, 'arc')), 1, [])
    v = s.p - s.c;
    if ~s.ccw
        v = flipud(v);
    end
    t = atan2(v(:, 2), v(:, 1));
    turn = mod(t(2) - t(1), 2 * pi);
    if norm(v(1, :) - v(2, :)) <= 1e-9 * norm(v(1, :))
        turn = 2 * pi;                     % a full circle
    end
    q = (0:3) * pi / 2;                    % the ends of a circle along the two axes
    q = q(mod(q - t(1), 2 * pi) <= turn);
    P = [P; s.c + norm(v(1, :)) * [cos(q); sin(q)].']; %#ok<AGROW>
end
a = [min(P(:, 1)), max(P(:, 1))];
b = [min(P(:, 2)), max(P(:, 2))];
end
