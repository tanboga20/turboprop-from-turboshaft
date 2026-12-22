function M = annotate(part, T, V, D, lang)
%ANNOTATE The tolerance frames, datums and roughness signs of a part, with their places.
%   M = gbd.cad.drw.annotate(part, T, V, D, lang): T the proposals (gbd.cad.drw.proposals), V the
%   views, D the dimensions (gbd.cad.drw.viewsOf, dimsOf), lang 'tr' or 'en'. One mark for
%   each sign or group of signs with one leader:
%     view      the view it stands at, that of its dimension or the main view
%     kind      'datum' or 'frame' (frames above each other, a roughness sign on top; or a
%               text on a line, for a splined length)
%     letter    of a datum
%     text      of such a line, '' else
%     frames    elements of T.frames, the lowest first
%     Ra        an element of T.surfaces, [] without one
%     also      keys of the proposals of equal surfaces that this mark stands for
%     dim       the dimension it belongs to, 0 for none: a datum axis and a tolerance zone
%               with a diameter are of the axis, so they stand in line with the dimension
%     targets   points of the surface [h v nh nv], mm of the part, and the way out of the
%               material; onExt true when they lie on the extension lines of dim instead (a
%               bore, which no leader reaches from outside)
%     stubs     targets on a line that extends the surface out of the view, [h v s]: s the
%               way out, 1 up and -1 down
%   Surfaces that are alike, the pin holes of a carrier and the seats of a housing on both
%   sides of its plane, get one mark; one the user changed is a note (gbd.cad.drw.notesOf).

M = struct('kind', {}, 'view', {}, 'surfaceId', {}, 'letter', {}, 'text', {}, 'frames', {}, 'Ra', {}, ...
    'also', {}, 'dim', {}, 'targets', {}, 'onExt', {}, 'stubs', {});
A = V(1);
S = reshape(part.surfaces, 1, []);
none = struct('view', A.name, 'surfaceId', '', 'letter', '', 'text', '', 'frames', T.frames([]), 'Ra', [], ...
    'also', {{}}, 'dim', 0, 'targets', [], 'onExt', false, 'stubs', []);

for d = T.datums
    s = S(strcmp({S.id}, d.surfaceIds{1}));
    m = none;
    m.kind = 'datum';
    m.surfaceId = s.id;
    m.letter = d.letter;
    if strcmp(d.kind, 'axis')
        m.dim = dimOf(d.surfaceIds);
    end
    M(end + 1) = place(m, s); %#ok<AGROW>
end

lead = alikeSurfaces(S, T);
for own = find(lead == 1:numel(S))         % the others go with one of these, or are a note
    s = S(own);
    sisters = {S(lead == own).id};
    F = T.frames(strcmp({T.frames.surfaceId}, s.id));
    Ra = T.surfaces(strcmp({T.surfaces.surfaceId}, s.id));
    also = {};
    if numel(sisters) > 1
        also = [{T.frames(ismember({T.frames.surfaceId}, sisters(2:end))).key}, ...
            {T.surfaces(ismember({T.surfaces.surfaceId}, sisters(2:end))).key}];
    end
    onAxis = strcmp({F.zone}, 'dia');
    for axis = [true false]
        m = none;
        m.kind = 'frame';
        m.surfaceId = s.id;
        m.frames = F(onAxis == axis);
        if ~isempty(Ra) && ~axis
            m.Ra = Ra(1);
        end
        if isempty(m.frames) && isempty(m.Ra)
            continue
        end
        m.also = also;
        if axis
            m.dim = dimOf({s.id});
        end
        M(end + 1) = place(m, s); %#ok<AGROW>
    end
end
for c = T.classes(strcmp({T.classes.kind}, 'spline_class'))
    m = none;
    m.kind = 'frame';
    m.surfaceId = c.surfaceId;
    m.text = sprintf(gbd.ui.str('drwsheet_spline', lang), c.class);
    M(end + 1) = place(m, S(strcmp({S.id}, c.surfaceId))); %#ok<AGROW>
end

    function k = dimOf(ids)
        k = find(arrayfun(@(x) strcmp(x.kind, 'diameter') && startsWith(x.view, 'section') ...
            && any(ismember(ids, x.surfaceId)), D), 1);
        if isempty(k)
            k = 0;
        end
    end

    function m = place(m, s)
        % the points of a surface a leader or a datum sign may stand on
        if ~isfinite(s.d)
            [m.targets, m.stubs] = planeTargets(s.z0);
            return
        end
        inside = isBore(part, s);
        if inside && m.dim == 0
            m.dim = dimOf({s.id});
        end
        if m.dim > 0
            m.view = D(m.dim).view;
        end
        m.onExt = inside && strcmp(m.kind, 'frame') && m.dim > 0 && (isempty(m.frames) || ~strcmp(m.frames(1).zone, 'dia'));
        f = [0.5 0.3 0.7 0.15 0.85].';
        h = s.z0 + f * (s.z1 - s.z0);
        o = ones(size(h));
        m.targets = [h, s.center(2) + o * s.d / 2, 0 * o, o; h, s.center(2) - o * s.d / 2, 0 * o, -o];
        if inside
            m.targets(:, 4) = -m.targets(:, 4);
        end
    end

    function in = inFaces(h, v)
        % the points [h v] that lie in the material that is cut
        in = false(size(v));
        for f = A.hatch
            in = in | inpolygon(repmat(h, size(v)), v, f{1}(:, 1), f{1}(:, 2));
        end
    end

    function [t, stubs] = planeTargets(z)
        % points on the edges of the cut faces at z, and where they leave the view
        t = zeros(0, 4);
        for k = 1:numel(A.hatch)
            p = A.hatch{k};
            q = p([2:end, 1], :);
            for i = find(abs(p(:, 1) - z) < 1e-6 & abs(q(:, 1) - z) < 1e-6 & abs(p(:, 2) - q(:, 2)) > 0.5).'
                v = p(i, 2) + [0.5; 0.3; 0.7; 0.15; 0.85] * (q(i, 2) - p(i, 2));
                out = 1 - 2 * inpolygon(z + 0.01, v(1), p(:, 1), p(:, 2));
                free = ~inFaces(z + 0.01 * out, v);
                t = [t; repmat(z, nnz(free), 1), v(free), repmat([out, 0], nnz(free), 1)]; %#ok<AGROW>
            end
        end
        [~, order] = sort(-abs(t(:, 2)));   % the outer ones are easier to reach
        t = t(order, :);
        at = A.mask(A.mask(:, 1) <= z + 1e-6 & A.mask(:, 3) >= z - 1e-6, :);
        stubs = [z, max(at(:, 4)), 1; z, min(at(:, 2)), -1];
        if ~isempty(t)
            stubs = [stubs, repmat(t(1, 3), 2, 1)];
        else
            stubs = [stubs, ones(2, 1)];
        end
    end
end

function yes = isBore(part, s)
% A cylinder seen from inside.
yes = any(strcmp(s.type, {'bearing_seat_housing', 'ring_seat', 'gear_bore', 'pin_bore'})) ...
    || strcmp(s.type, 'seat') && strcmp(part.kind, 'carrier') ...
    || strcmp(s.type, 'raceway') && strcmp(part.kind, 'gear') ...
    || strcmp(s.type, 'gear_teeth') && strcmp(part.kind, 'ring');
end
