function S = outline(part)
%OUTLINE The steps of the outside of a part, which a forged blank follows.
%   S = gbd.prod.outline(part) for a gbd.cad.newPart: rows [z0 z1 D] along the axis in the
%   frame of the part, the largest diameter of the part between z0 and z1 [mm], from its lowest
%   to its highest z. Grooves and chamfers count as filled where they are narrower than the
%   stretch between two corners, pockets, holes and the bore always. A part without a profile
%   and without features (gbd.prod.manualPart) is one cylinder, D by L.

W = zeros(0, 3);                           % z0, z1 and the radius of every piece
if ~isempty(part.profile)
    W = swept(part.profile);
else
    for f = reshape(part.features, 1, [])
        a = f.args;
        if strcmp(f.type, 'Shaft')
            W = [W; swept(a.profile)]; %#ok<AGROW>
        elseif strcmp(f.type, 'Pad')
            W(end + 1, :) = [a.z0, a.z1, farthest(a)]; %#ok<AGROW>
        end
    end
end
if isempty(W)
    E = gbd.prod.envelope(part);
    S = [0, E.L, E.D];
    return
end
z = unique(W(:, 1:2));
z = z([true; diff(z) > 1e-9]);
S = [z(1:end - 1), z(2:end), zeros(numel(z) - 1, 1)];
for k = 1:size(S, 1)
    m = mean(S(k, 1:2));
    S(k, 3) = 2 * max([0; W(W(:, 1) < m & W(:, 2) > m, 3)]);
end
S = S([true; abs(diff(S(:, 3))) > 1e-9], :);          % neighbours of one diameter are one step
S(:, 2) = [S(2:end, 1); z(end)];
end

function W = swept(profile)
% The edges of a profile (r, z), each with its stretch along z and its largest r. An arc
% counts with the r of its ends or, where it passes there, of its outermost point.
W = zeros(0, 3);
for s = reshape(profile, 1, [])
    r = max(s.p(:, 1));
    if strcmp(s.type, 'arc')
        v = s.p - s.c;
        if ~s.ccw
            v = flipud(v);
        end
        t = atan2(v(:, 2), v(:, 1));
        if mod(-t(1), 2 * pi) <= mod(t(2) - t(1), 2 * pi)
            r = s.c(1) + norm(v(1, :));
        end
    end
    if abs(diff(s.p(:, 2))) > 1e-9
        W(end + 1, :) = [min(s.p(:, 2)), max(s.p(:, 2)), r]; %#ok<AGROW>
    end
end
end

function r = farthest(a)
% The largest distance of a pad from the axis.
r = 0;
if isfield(a, 'outline') && ~isempty(a.outline)
    for s = reshape(a.outline, 1, [])
        d = hypot(s.p(:, 1), s.p(:, 2));
        if strcmp(s.type, 'arc')           % its point on the ray from the axis through its centre
            v = s.p - s.c;
            if ~s.ccw
                v = flipud(v);
            end
            t = atan2(v(:, 2), v(:, 1));
            full = norm(diff(v)) <= 1e-9 * norm(v(1, :));
            at = atan2(s.c(2), s.c(1));
            if full || norm(s.c) < 1e-9 || mod(at - t(1), 2 * pi) <= mod(t(2) - t(1), 2 * pi)
                d(end + 1) = norm(s.c) + norm(v(1, :)); %#ok<AGROW>
            end
        end
        r = max([r; d(:)]);
    end
else
    for c = a.circles.'
        r = max(r, hypot(c(1), c(2)) + c(3) / 2);
    end
end
end
