function s = pushed(d, D, D_o, side, load, r)
%PUSHED What holds the liner of a four-point bearing against its axial load, as it is drawn.
%   s = gbd.arch.layout.pushed(d, D, D_o, side, load, r): d the shaft, D the outer diameter of its
%   bearings, D_o that of the liner [mm], side and load those of gbd.cad.plan.linerHold, which
%   sizes the step, the ring and its screws; r gbd.arch.layout.drawnRules. s has the fields
%     t         the step of the housing along the axis [mm]
%     step, D_step   the volume of a full disc of the step's outside, less its bore [mm^3], and
%               the diameter of its bore
%     ring, D_ring, front   the volume of the bolted ring, its outer diameter, and how far it
%               and the heads of its screws stand before the liner [mm]
%     D_pad, L_pad, taps    the solid of the housing round the screws and the volume of the holes
%     screws    the volume of the screws and of their wire inserts [mm^3]
%   All are 0 without a load; d, D and D_o may then be arrays (gbd.goal.bound asks for many
%   shafts at once).

if ~(load.P > 0)
    [s.t, s.step, s.D_step, s.ring, s.D_ring, s.front, s.D_pad, s.L_pad, s.taps, s.screws] = deal(0);
    return
end
persistent known                                % a search asks for the same few shafts thousands of times
key = [d, D, D_o, side, load.P, load.M, load.way];
if isempty(known) || size(known.keys, 1) > 400 || ~isequal(known.alloy, r.alloy)
    known = struct('keys', zeros(0, 7), 's', {{}}, 'alloy', r.alloy);
end
k = find(all(known.keys == key, 2), 1);
if ~isempty(k)
    s = known.s{k};
    return
end
s = sized(d, D, D_o, side, load, r);
known.keys(end + 1, :) = key;
known.s{end + 1} = s;
end

function s = sized(d, D, D_o, side, load, r)
h = gbd.cad.plan.linerHold(struct('d', {d, d}, 'D', {D, D}), D_o, side, load, zeros(0, 3), r.alloy);
q = h.screw;
circle = @(D) pi / 4 * D.^2;
T = r.thread([r.thread.size] == string(q.thread));
[s.t, s.D_step] = deal(h.step.t, h.step.D);
s.step = (circle(h.step.D_o) - circle(h.step.D)) * h.step.t;
s.ring = (circle(h.ring.D_o) - circle(h.ring.D_i) - q.n * circle(q.hole)) * h.ring.t;
[s.D_ring, s.front] = deal(h.ring.D_o, h.ring.t + q.head);
[s.D_pad, s.L_pad, s.taps] = deal(h.pad.D, h.pad.L, q.n * circle(q.tap) * q.depth);
s.screws = q.n * (sqrt(3) / 2 * T.s^2 * T.k + circle(q.d - 0.6495 * T.P) * q.L + pi * q.d * 0.65 * T.P * q.insert);
end
