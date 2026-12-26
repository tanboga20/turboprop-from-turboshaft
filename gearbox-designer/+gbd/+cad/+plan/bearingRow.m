function [b, tight] = bearingRow(shaft, d, sel, x)
%BEARINGROW The main bearings of a shaft: their sizes and places, and the liners round them.
%   [b, tight] = gbd.cad.plan.bearingRow(shaft, d, sel, x)
%
%   shaft: 'pinion', 'mid' or 'idler' (a shaft with a gear between two rollers, with a QJ)
%   or 'prop' (two rollers and a QJ). d [mm] its diameter, sel the selections of
%   gbd.cad.partPlan, [] for none. The rollers stand where the shaft calculation has them,
%   so that the CAD shows the shaft that was calculated. x [mm], along the axis:
%     a gear shaft
%       ends     the middles of its two rollers in the shaft calculation
%       face     the first face that turns behind the rear roller
%       lo, hi   what the front roller lies between: the last face before it, the first
%                after it, Inf for none
%       closed   true where the outside of the housing lies ahead of the front roller and
%                the shaft ends there: its liner then has a closed end
%       beside   how far from the axis a gear passes the front roller, with its clearance,
%                Inf for none: the liner gets as thin as that asks for
%     the propeller shaft
%       span     the bearing span of the shaft calculation (in.prop_span)
%       from     the first place its inner roller may start at, behind a carrier; or
%       gear     the two faces of the gear it carries, which then stands midway between the
%                rollers, as in the calculation
%     load       the axial load of the shaft (a field of gbd.cad.plan.axialLoads): the liner of
%                its four-point bearing then stands between a step and a bolted ring
%                (gbd.cad.plan.linerHold). Left out: no load, no step
%     lined      true for steel liners round the bearings (gbd.cad.plan.linerSeat), false or
%                left out for bearings in the bare housing
%     cast       the metal of the housing round them (gbd.mat.physics), A357 when it is left out
%   b is a struct array with position, kind ('roller' or 'qj'), kB, d, D, B [mm], z [mm] of
%   the first face, sel (the selection, []) and D_shaft, the outer diameter its shoulder is
%   made for (that of the mass model where the selected bearing is no larger than the
%   shaft), and seat, the liner it sits in (gbd.cad.plan.linerSeat), [] without liners. Where a
%   gear leaves no room for one, seat has the bearing's own diameter and an empty where. The
%   order is along z, the two rollers the first and the last of a propeller shaft.
%
%   Sizes: those of the selection, else the rule of the mass model, D = bearing_D_slope d +
%   bearing_D_offset, B = bearing_B_ratio D kB with kB = bearing_kB_qj for the QJ of the
%   propeller shaft and 1 for the others.
%   The QJ of a gear shaft stands behind its rear roller, in a boss outside the rear wall, as
%   there is no room for it before the gear. That of the propeller shaft stands behind the
%   outer roller. With liners the shoulder that feeds both with oil stands between a QJ and its
%   roller: the QJ stands off by its width, the rollers stay where the calculation has them.
%   The liner of a single roller has its shoulder behind the roller, ahead of it where there is
%   no room, and none where neither side has any. A bearing gives way where running_clearance to its neighbours would be
%   lost; the span then departs from the calculation, which gbd.cad.plan.finish reports.
%   tight is the finding bearing_tight where the front roller of a gear shaft is wider than
%   the room from lo to hi, [] otherwise; it then stands at lo and runs over hi.

c = gbd.cad.rule('running_clearance');
tight = [];
given = struct('lined', false, 'cast', [], 'closed', false, 'beside', Inf, 'load', struct('P', 0, 'M', Inf, 'way', 1));
for f = reshape(setdiff(fieldnames(given), fieldnames(x)), 1, [])
    x.(f{1}) = given.(f{1});
end
[one, two] = deal(0);
if x.lined
    [one, two] = deal(gbd.cad.plan.shoulderWidth(1), gbd.cad.plan.shoulderWidth(2));
end
if strcmp(shaft, 'prop')
    inner = sized([shaft '_roller_in'], 'roller', 1, d, sel);
    outer = sized([shaft '_roller_out'], 'roller', 1, d, sel);
    qj = sized([shaft '_qj'], 'qj', gbd.cad.rule('bearing_kB_qj'), d, sel);
    hold = holdOf([qj, outer], 1, x);
    step = stepOf(hold);                                   % stands behind the QJ, off what turns there
    if isfield(x, 'gear')
        middle = mean(x.gear);
        inner.z = min(middle - (x.span + inner.B) / 2, x.gear(1) - c - inner.B);
        outer.z = max(middle + (x.span - outer.B) / 2, x.gear(2) + c + step + qj.B + two);
    else
        inner.z = x.from;
        outer.z = max(inner.z + inner.B / 2 + x.span - outer.B / 2, inner.z + inner.B + one + c * (step > 0) + step + qj.B + two);
    end
    qj.z = outer.z - two - qj.B;
    b = [inner, qj, outer];
    if x.lined
        side = 1;
        if isfield(x, 'gear') && inner.z + inner.B + one > x.gear(1) - c + 1e-9
            side = 0;                                      % the gear stands close beside it
        end
        b(1).seat = gbd.cad.plan.linerSeat(1, 'in', inner, struct('side', side, 'cast', x.cast));
        [b(2:3).seat] = deal(held(gbd.cad.plan.linerSeat(2, 'out', b(2:3), struct('cast', x.cast)), hold));
    end
else
    rear = sized([shaft '_roller'], 'roller', 1, d, sel);
    front = rear;
    qj = sized([shaft '_qj'], 'qj', 1, d, sel);
    hold = holdOf([qj, rear], -1, x);
    rear.z = min(x.ends(1) - rear.B / 2, x.face - c - stepOf(hold) - rear.B);
    front.z = max(min(x.ends(2) - front.B / 2, x.hi - c - front.B), x.lo + c);
    qj.z = rear.z - two - qj.B;
    b = [qj, rear, front];
    if x.lined
        side = 0;
        if x.closed
            side = 1;
        elseif front.z - one >= x.lo + c - 1e-9
            side = -1;
        elseif front.z + front.B + one <= x.hi - c + 1e-9
            side = 1;
        end
        [b(1:2).seat] = deal(held(gbd.cad.plan.linerSeat(1, 'rear', b(1:2), struct('cast', x.cast)), hold));
        t = floor(2 * (x.beside - front.D / 2)) / 2;       % what the gear leaves, in steps of 0.5 mm
        if t >= gbd.cad.rule('liner_t')
            t = [];
        end
        if isempty(t) || t >= gbd.cad.rule('liner_t_min')
            b(3).seat = gbd.cad.plan.linerSeat(2, 'front', front, struct('side', side, 'closed', x.closed, 't', t, 'cast', x.cast));
        else
            b(3).seat = bare(front);
        end
    end
    room = x.hi - x.lo - 2 * c;
    if front.B > room + 1e-9
        ids = struct('pinion', 'pinion', 'mid', 'mid_shaft', 'idler', 'idler_pinion');
        name = gbd.calc.shared.say(['cad_part_' ids.(shaft)]);
        tight = gbd.cad.plan.finding('bearing_tight', name, front.B, room);
    end
end
end

function h = holdOf(b, side, x)
% What keeps the liner of the two bearings b in the housing, [] without liners or load.
h = [];
if x.lined
    gap = gbd.cad.plan.ringGap({b.kind});
    size_ = gbd.cad.plan.linerSize(max([b.D] + 2 * gap), gbd.cad.rule('housing_wall'), [], x.cast, [[b.d]; [b.D]; gap].');
    h = gbd.cad.plan.linerHold(b, size_.D_out, side, x.load, zeros(0, 3), x.cast);
end
end

function t = stepOf(h)
% The room the step takes along the axis.
t = 0;
if ~isempty(h)
    t = h.step.t;
end
end

function s = held(s, h)
s.hold = gbd.cad.plan.linerHold(h, s);
end

function s = bare(b)
% The seat of a bearing beside which there is no room for a liner.
s = struct('no', 2, 'where', '', 'closed', false, 'z0', b.z, 'z1', b.z + b.B, 'D_out', b.D, 'flange', [], 'oil', NaN, 'ri', NaN, ...
    'bearings', struct('position', b.position, 'kind', b.kind, 'd', b.d, 'D', b.D, 'z0', b.z, 'z1', b.z + b.B, 'bore', b.D), ...
    'size', [], 'hold', []);
end

function b = sized(position, kind, kB, d, sel)
% One bearing without its place.
D = gbd.cad.rule('bearing_D_slope') * d + gbd.cad.rule('bearing_D_offset');
b = struct('position', position, 'kind', kind, 'kB', kB, 'd', d, 'D', D, ...
    'B', gbd.cad.rule('bearing_B_ratio') * D * kB, 'z', NaN, 'sel', [], 'D_shaft', D, 'seat', []);
if isempty(sel)
    return
end
k = find(ismember({sel.position}, {position, regexprep(position, '_(in|out)$', '')}), 1, 'last');
if isempty(k)
    return
end
b.sel = sel(k);
[b.d, b.D, b.B] = deal(b.sel.d, b.sel.D, b.sel.B);
if b.D > d
    b.D_shaft = b.D;
end
end
