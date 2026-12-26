function S = smallParts(P, x)
%SMALLPARTS The bolts, screws, dowels, pins and snap rings of a gearbox as its section shows them.
%   S = smallParts(P, x): P the part plan of a whole design, x [mm] the plane of the section. A
%   struct array, an element for each row of P.layout.hardware that can be drawn there, in the
%   coordinates [z y] of the plane:
%     id       that of the row
%     boxes    rows [z0 y0 z1 y1], the outline of one piece; the snap ring is cut twice
%     filled   true for a piece that takes the place of the parts round it, false for one that
%              stands beside them
%   None of them need lie in the plane: one bolt, one dowel and one ring pin are drawn turned
%   into it, the bolt above the axis and the dowel below it. The bolt has its head on the side
%   of the engine (assumption of the app); the end of its thread is a line where it has a plain shank. These stand in the
%   plane x = 0. The screw of a ring
%   before a liner, its wire insert and the pin of a bearing ring are drawn in the plane of the
%   axis they stand round, one piece of each size. Sizes: data/cad/fasteners.csv,
%   gbd.cad.plan.ringHold, gbd.cad.plan.linerHold, gbd.cad.plan.ringSlot.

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
screws();
pins();
if x ~= 0
    return
end
bolt = H(strcmp({H.id}, 'joint_bolt'));
if ~isempty(bolt)
    B = table2struct(T(T.size == string(strtok(bolt.size)), :));
    y = max(c(:, 2));
    L = sscanf(extractAfter(bolt.size, 'x'), '%f');
    w = B.washer_h;
    shank = L - gbd.cad.plan.boltThread(B.d, L);
    put('joint_bolt', [z(1) - w - B.k, y - B.s / 2, z(1) - w, y + B.s / 2; ...
        repmat([z(1) - w, y - B.d / 2, z(1) - w + shank, y + B.d / 2], shank > 0, 1); ...
        z(1) - w + shank, y - B.d / 2, z(1) - w + L, y + B.d / 2], true);
    put('joint_nut', [z(2) + w, y + B.d / 2, z(2) + w + B.m, y + B.s / 2; z(2) + w, y - B.s / 2, z(2) + w + B.m, y - B.d / 2], false);
    put('joint_washer', [z(1) - w, y + B.d / 2, z(1), y + B.washer_d2 / 2; z(1) - w, y - B.washer_d2 / 2, z(1), y - B.d / 2; ...
        z(2), y + B.d / 2, z(2) + w, y + B.washer_d2 / 2; z(2), y - B.washer_d2 / 2, z(2) + w, y - B.d / 2], false);
end
dowel = F(strcmp({F.name}, 'DowelHoles'));
if ~isempty(dowel)
    d = dowel.args.circles(1, 3);
    y = min(c(:, 2));
    L = sscanf(extractAfter(H(strcmp({H.id}, 'joint_dowel')).size, 'x'), '%f');
    put('joint_dowel', [z(2) - L, y - d / 2, z(2), y + d / 2], true);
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
    at = (min([h.lip_z(2), h.groove_z(2)]) + max([h.lip_z(1), h.groove_z(1)])) / 2 + h.L / 2 * [-1 1];
    put(['ring_pin' tag{k}], [at(1), r - h.d / 2, at(2), r + h.d / 2], true);
    put(['ring_snap' tag{k}], [h.groove_z(1), h.snap_d_i / 2, h.groove_z(2), h.groove_d / 2; ...
        h.groove_z(1), -h.groove_d / 2, h.groove_z(2), -h.snap_d_i / 2], false);
end

    function screws()
        % the screws of the rings before the liners, with their wire inserts
        for h = [P.layout.liners.hold]
            if abs(h.xy(1) - x) > 1e-6
                continue
            end
            q = h.screw;
            up = 1 - 2 * (max(sind(q.angles)) < max(-sind(q.angles)) - 1e-9);      % where a screw is nearest to the plane
            y = h.xy(2) + up * q.D_bc / 2;
            B = table2struct(T(T.size == string(q.thread), :));
            out = h.ring.z(1 + (h.side > 0));                  % the outer face of the ring
            pad = h.ring.z(1 + (h.side < 0));
            along = @(a, b) sort([a, b]);
            head = along(out, out + h.side * B.k);
            shank = along(out, out - h.side * q.L);
            wire = along(pad, pad - h.side * q.insert);
            size1 = sprintf('%s x %g - %s', q.thread, q.L, q.class);
            size2 = sprintf('%s x %g mm', q.thread, q.insert);
            row = find(strcmp({H.size}, size1) & [strcmp({H(2:end).size}, size2), false], 1);     % the insert after its screw
            one(row, [head(1), y - B.s / 2, head(2), y + B.s / 2; shank(1), y - q.d / 2, shank(2), y + q.d / 2]);
            one(row + 1, [wire(1), y + q.d / 2, wire(2), y + q.tap / 2; wire(1), y - q.tap / 2, wire(2), y - q.d / 2]);
        end
    end

    function pins()
        % the pins through the walls of the liners into the slots of the bearing rings
        for p = P.parts(strcmp({P.parts.kind}, 'liner'))
            value = @(name) p.params(strcmp({p.params.name}, name)).value;
            for at1 = p.instances
                if abs(at1.t(1) - x) > 1e-6
                    continue
                end
                for n = find(ismember({'d_pin_1', 'd_pin_2'}, {p.params.name}))
                    [d1, L1] = deal(value(sprintf('d_pin_%d', n)), value(sprintf('L_pin_%d', n)));
                    zp = at1.t(3) + at1.R(3, 3) * value(sprintf('z_pin_%d', n));
                    y1 = at1.t(2) + value('D_out') / 2;        % its outer end lies at the housing
                    row = find(startsWith({H.id}, 'slot_pin') & strcmp({H.size}, sprintf('%g x %g mm', d1, L1)), 1);
                    one(row, [zp - d1 / 2, y1 - L1, zp + d1 / 2, y1]);
                end
            end
        end
    end

    function one(line, boxes)
        % the first piece of a row of the list
        if ~isempty(line) && ~any(strcmp({S.id}, H(line).id))
            put(H(line).id, boxes, true);
        end
    end

    function put(id, boxes, filled)
        if any(strcmp({H.id}, id))
            S(end + 1) = struct('id', id, 'boxes', boxes, 'filled', filled);
        end
    end
end
