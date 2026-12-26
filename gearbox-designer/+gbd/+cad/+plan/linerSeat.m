function s = linerSeat(no, where, b, x)
%LINERSEAT The steel liner round the bearings that stand side by side in a wall.
%   s = gbd.cad.plan.linerSeat(no, where, b, x)
%
%   no: the number of the seat on its shaft; where: 'rear', 'front', 'in' or 'out'. b: one
%   bearing or two (gbd.cad.plan.bearingRow) with d, D, B, z, in the order of z. Fields of x,
%   every one optional:
%     side     where the shoulder of a single bearing stands: 1 ahead of it (larger z), -1
%              behind it, 0 for a liner without a shoulder, as it has no room there
%     closed   true: the shoulder is a closed end, as nothing passes through it and the outside
%              lies behind
%     t        the wall of the liner [mm] where a gear passes beside the seat
%     cast     the metal of the housing (gbd.mat.physics), A357 without it
%
%   A liner has one shoulder inside, against which the outer rings stand: between the two
%   bearings of a pair, else on the free side of the bearing. It carries the oil too, from a
%   groove round the liner through a radial drilling to jets that aim between the inner ring
%   and the cage. So it is as wide as a clearance of running_clearance to the cage on each
%   side with a bearing, the land beside the drilling (liner_land) on both sides and the
%   drilling (liner_drill) need: 9 mm for one bearing and 11 mm for two. Where the bearings
%   are so unlike that no height is left for it, as with a selected bearing far too small for
%   its shaft, there is none.
%   Fields of s, lengths in mm in the frame of the assembly:
%     no, where, closed
%     z0, z1    the ends of the liner
%     D_out     its outside diameter, the bore of the housing
%     flange    the two faces of the shoulder, [] without one
%     oil       z of the middle of the drilling, NaN without a shoulder
%     ri        radius of the bore of the shoulder, running_clearance off the shaft shoulder
%               d + shoulder_ratio (D - d); 0 for a closed end, NaN without a shoulder
%     bearings  struct array position, kind, d, D, z0, z1 and bore, D and the room round the ring
%               (gbd.cad.plan.ringGap)
%     size      gbd.cad.plan.linerSize
%     hold      what keeps it from sliding along its axis (gbd.cad.plan.linerHold), []

given = struct('side', 0, 'closed', false, 't', [], 'cast', []);
for f = reshape(fieldnames(x), 1, [])
    given.(f{1}) = x.(f{1});
end
gap = gbd.cad.plan.ringGap({b.kind});
size_ = gbd.cad.plan.linerSize(max([b.D] + 2 * gap), gbd.cad.rule('housing_wall'), given.t, given.cast, [[b.d]; [b.D]; gap].');
s = struct('no', no, 'where', where, 'closed', given.closed, 'z0', b(1).z, 'z1', b(end).z + b(end).B, ...
    'D_out', size_.D_out, 'flange', [], 'oil', NaN, 'ri', NaN, 'bearings', struct('position', {b.position}, 'kind', {b.kind}, ...
    'd', {b.d}, 'D', {b.D}, 'z0', {b.z}, 'z1', num2cell([b.z] + [b.B]), 'bore', num2cell([b.D] + 2 * gap)), ...
    'size', size_, 'hold', []);
W = gbd.cad.plan.shoulderWidth(numel(b));
near = gbd.cad.rule('running_clearance') + gbd.cad.rule('liner_land') + gbd.cad.rule('liner_drill') / 2;
ri = max([b.d] / 2 + gbd.cad.rule('shoulder_ratio') * ([b.D] - [b.d]) / 2) + gbd.cad.rule('running_clearance');
rim = min([b.D] / 2 - gbd.cad.rule('outer_land') * ([b.D] - [b.d]) / 2);
if ri + gbd.cad.rule('liner_drill') + gbd.cad.rule('liner_land') > rim
    return                                                 % no height for jets between shaft and outer ring
end
if numel(b) == 2 || given.side ~= 0
    s.ri = ri * ~given.closed;
end
if numel(b) == 2
    s.flange = b(1).z + b(1).B + [0, W];
    s.oil = mean(s.flange);
elseif given.side > 0
    s.flange = s.z1 + [0, W];
    s.oil = s.z1 + near;
    s.z1 = s.z1 + W;
elseif given.side < 0
    s.flange = s.z0 - [W, 0];
    s.oil = s.z0 - near;
    s.z0 = s.z0 - W;
end
end
