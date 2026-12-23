function S = smallParts(P)
%SMALLPARTS The bolts, dowels, pins and snap rings of a gearbox as its section shows them.
%   S = smallParts(P): P the part plan of a whole design. A struct array, an element for each row
%   of P.layout.hardware that can be drawn, in the coordinates [z y] of the plane x = 0:
%     id       that of the row
%     boxes    rows [z0 y0 z1 y1], the outline of one piece; the snap ring is cut twice
%     filled   true for a piece that takes the place of the parts round it, false for one that
%              stands beside them
%   None of them need lie in the plane: one bolt, one dowel and one ring pin are drawn turned
%   into it, the bolt above the axis and the dowel below it. The bolt has its head on the side
%   of the engine (assumption of the app). Sizes: data/cad/fasteners.csv, gbd.cad.plan.ringHold.

S = struct('id', {}, 'boxes', {}, 'filled', {});
if ~isfield(P, 'layout') || ~isfield(P.layout, 'hardware')
    return
end
H = P.layout.hardware;
housing = P.parts(strcmp({P.parts.kind}, 'housing'));
F = housing(1).features;
flange = arrayfun(@(p) p.features(strcmp({p.features.name}, 'Flange')).args, housing);
z = [min([flange.z0]), max([flange.z1])];
c = F(strcmp({F.name}, 'FlangeHoles')).args.circles;
root = fileparts(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))));
T = gbd.lib.readLibrary(fullfile(root, 'data', 'cad', 'fasteners.csv'), {'d', 's', 'k', 'm', 'washer_d2', 'washer_h'});
bolt = H(strcmp({H.id}, 'joint_bolt'));
if ~isempty(bolt)
    B = table2struct(T(T.size == string(strtok(bolt.size)), :));
    y = max(c(:, 2));
    L = sscanf(extractAfter(bolt.size, 'x'), '%f');
    w = B.washer_h;
    put('joint_bolt', [z(1) - w - B.k, y - B.s / 2, z(1) - w, y + B.s / 2; z(1) - w, y - B.d / 2, z(1) - w + L, y + B.d / 2], true);
    put('joint_nut', [z(2) + w, y + B.d / 2, z(2) + w + B.m, y + B.s / 2; z(2) + w, y - B.s / 2, z(2) + w + B.m, y - B.d / 2], false);
    put('joint_washer', [z(1) - w, y + B.d / 2, z(1), y + B.washer_d2 / 2; z(1) - w, y - B.washer_d2 / 2, z(1), y - B.d / 2; ...
        z(2), y + B.d / 2, z(2) + w, y + B.washer_d2 / 2; z(2), y - B.washer_d2 / 2, z(2) + w, y - B.d / 2], false);
end
dowel = F(strcmp({F.name}, 'DowelHoles'));
if ~isempty(dowel)
    d = dowel.args.circles(1, 3);
    y = min(c(:, 2));
    put('joint_dowel', [z(1), y - d / 2, z(2), y + d / 2], true);
end
if ~isfield(P.layout, 'cast')
    return
end
walls = P.layout.cast.walls;
walls = walls(~cellfun(@isempty, {walls.hold}));
for k = 1:numel(walls)
    tag = {'', '2'};
    h = walls(k).hold;
    r = h.groove_d / 2 - gbd.cad.rule('ring_snap_depth');      % the outside of the ring
    at = [min([h.lip_z(2), h.groove_z(2)]), max([h.lip_z(1), h.groove_z(1)])];
    put(['ring_pin' tag{k}], [at(1), r - h.d / 2, at(2), r + h.d / 2], true);
    put(['ring_snap' tag{k}], [h.groove_z(1), h.snap_d_i / 2, h.groove_z(2), h.groove_d / 2; ...
        h.groove_z(1), -h.groove_d / 2, h.groove_z(2), -h.snap_d_i / 2], false);
end

    function put(id, boxes, filled)
        if any(strcmp({H.id}, id))
            S(end + 1) = struct('id', id, 'boxes', boxes, 'filled', filled);
        end
    end
end
