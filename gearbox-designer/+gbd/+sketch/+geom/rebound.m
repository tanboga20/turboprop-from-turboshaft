function ref = rebound(M0, M, made, cut, ref, piece)
%REBOUND A reference to a place of an entity after an operation.
%   ref = gbd.sketch.geom.rebound(M0, M, made, cut, ref, piece): ref is [id n], n a place
%   (gbd.sketch.geom.featureAt) or, with piece true, a piece of the entity
%   (gbd.sketch.geom.pieces); M0, M, made and cut as for gbd.sketch.geom.follow. After a cut
%   the place is the one at the same point, the piece the one with the longest stretch in
%   common, of the entity itself and those made; [0 0] when there is none.

k = find([M.entities.id] == ref(1), 1);
k0 = find([M0.entities.id] == ref(1), 1);
if isempty(k0)                                      % the reference is newer than M0
    k0 = k;
    M0 = M;
end
if isempty(k0)
    ref = [0 0];
    return
end
old = M0.entities(k0);
if ~cut || (~isempty(k) && isequal(old.geom, M.entities(k).geom))
    if isempty(k) || ~exists(M.entities(k), ref(2), piece)
        ref = [0 0];
    end
    return
end
E = M.entities([k, find(ismember([M.entities.id], made))]);
if piece
    P = gbd.sketch.geom.pieces(old.type, old.geom);
    if ref(2) < 1 || ref(2) > size(P, 1)
        ref = [0 0];
        return
    end
    P = P(ref(2), :);
    best = 1e-9;
    new = [0 0];
    for e = E
        Q = gbd.sketch.geom.pieces(e.type, e.geom);
        for n = 1:size(Q, 1)
            long = common(P, Q(n, :));
            if long > best
                best = long;
                new = [e.id, n];
            end
        end
    end
    ref = new;
    return
end
[q, r] = gbd.sketch.geom.featureAt(old, ref(2));
new = [0 0];
for e = E
    n = placesOf(e);
    for j = n
        [x, s] = gbd.sketch.geom.featureAt(e, j);
        if ~isempty(q) && norm(x - q) <= 1e-6 && abs(s - r) <= 1e-6
            new = [e.id, j];
            break
        end
    end
    if new(1) ~= 0
        break
    end
end
if new(1) == 0 && ~isempty(k) && any(strcmp(old.type, {'line', 'arc'})) && strcmp(old.type, M.entities(k).type)
    new = ref;                                      % the end that was cut or lengthened
end
ref = new;
end

function tf = exists(e, n, piece)
if piece
    tf = n >= 1 && n <= size(gbd.sketch.geom.pieces(e.type, e.geom), 1);
else
    tf = ~isempty(gbd.sketch.geom.featureAt(e, n));
end
end

function n = placesOf(e)
% The numbers of the places of an entity.
switch e.type
    case 'circle'
        n = 0;
    case 'arc'
        n = [1 2 0];
    case 'polyline'
        P = gbd.sketch.geom.pieces(e.type, e.geom);
        n = [1:size(e.geom.p, 1), -find(P(:, 7) > 0).'];
    otherwise
        n = 1:size(e.geom.p, 1);
end
end

function long = common(P, Q)
% The length two pieces have in common; 0 when they lie on different lines or circles.
long = 0;
L = gbd.sketch.geom.lengths(P);
if (P(7) > 0) ~= (Q(7) > 0)
    return
end
if P(7) > 0
    if norm(P(5:7) - Q(5:7)) > 1e-6
        return
    end
    middle = gbd.sketch.geom.part(Q, gbd.sketch.geom.lengths(Q) / 2, gbd.sketch.geom.lengths(Q));
    if gbd.sketch.geom.place(P, middle(1), middle(2)) <= L
        long = min(L, gbd.sketch.geom.lengths(Q));
    end
    return
end
u = (P(3:4) - P(1:2)) / L;
w = [Q(1:2); Q(3:4)] - P(1:2);
if any(abs(w * [-u(2); u(1)]) > 1e-6)
    return
end
s = sort(w * u.');
long = max(0, min(L, s(2)) - max(0, s(1)));
end
