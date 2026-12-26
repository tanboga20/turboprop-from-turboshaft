function P = halfSection(part, phi)
%HALFSECTION The cut face of a part in one half-plane through its axis.
%   P = halfSection(part, phi): the body of part (gbd.cad.newPart) in the half-plane at the
%   angle phi [rad], a polyshape in z and the distance r from the axis; the teeth of a gear
%   count as a full ring.

P = polyshape();
made = struct();
for f = reshape(part.features, 1, [])
    a = f.args;
    switch f.type
        case 'Shaft'
            q = pointsOf(a.profile);
            P = union(P, polyshape(q(:, 2), q(:, 1)));
        case {'Pad', 'Pocket'}
            if ~isfield(a, 'points')
                made.(f.name) = f;
                P = carried(P, f.type, a, phi);
            end
        case 'CircPattern'
            if isfield(made, a.of)
                for k = 1:f.count - 1
                    P = carried(P, made.(a.of).type, made.(a.of).args, phi - k * a.step * pi / 180);
                end
            end
    end
end
end

function P = carried(P, type, a, phi)
% P with a pad added or a pocket cut out.
for w = spans(a, phi).'
    box = polyshape([a.z0 a.z1 a.z1 a.z0], [w(1) w(1) w(2) w(2)]);
    if strcmp(type, 'Pad')
        P = union(P, box);
    else
        P = subtract(P, box);
    end
end
end
