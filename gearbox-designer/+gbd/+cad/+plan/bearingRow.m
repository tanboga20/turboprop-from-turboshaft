function [b, tight] = bearingRow(shaft, d, sel, x)
%BEARINGROW The main bearings of a shaft: their sizes and places.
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
%     the propeller shaft
%       span     the bearing span of the shaft calculation (in.prop_span)
%       from     the first place its inner roller may start at, behind a carrier; or
%       gear     the two faces of the gear it carries, which then stands midway between the
%                rollers, as in the calculation
%   b is a struct array with position, kind ('roller' or 'qj'), kB, d, D, B [mm], z [mm] of
%   the first face, sel (the selection, []) and D_shaft, the outer diameter its shoulder is
%   made for (that of the mass model where the selected bearing is no larger than the
%   shaft). The order is along z, the two rollers the first and the last of a propeller shaft.
%
%   Sizes: those of the selection, else the rule of the mass model, D = bearing_D_slope d +
%   bearing_D_offset, B = bearing_B_ratio D kB with kB = bearing_kB_qj for the QJ of the
%   propeller shaft and 1 for the others.
%   The QJ of a gear shaft stands behind its rear roller, in a boss outside the rear wall, as
%   there is no room for it before the gear. That of the propeller shaft stands behind the
%   outer roller. A bearing gives way where running_clearance to its neighbours would be
%   lost; the span then departs from the calculation, which gbd.cad.plan.finish reports.
%   tight is the finding bearing_tight where the front roller of a gear shaft is wider than
%   the room from lo to hi, [] otherwise; it then stands at lo and runs over hi.

c = gbd.cad.rule('running_clearance');
tight = [];
if strcmp(shaft, 'prop')
    inner = sized([shaft '_roller_in'], 'roller', 1, d, sel);
    outer = sized([shaft '_roller_out'], 'roller', 1, d, sel);
    qj = sized([shaft '_qj'], 'qj', gbd.cad.rule('bearing_kB_qj'), d, sel);
    if isfield(x, 'gear')
        middle = mean(x.gear);
        inner.z = min(middle - (x.span + inner.B) / 2, x.gear(1) - c - inner.B);
        outer.z = max(middle + (x.span - outer.B) / 2, x.gear(2) + c + qj.B);
    else
        inner.z = x.from;
        outer.z = max(inner.z + inner.B / 2 + x.span - outer.B / 2, inner.z + inner.B + qj.B);
    end
    qj.z = outer.z - qj.B;
    b = [inner, qj, outer];
else
    rear = sized([shaft '_roller'], 'roller', 1, d, sel);
    front = rear;
    qj = sized([shaft '_qj'], 'qj', 1, d, sel);
    rear.z = min(x.ends(1) - rear.B / 2, x.face - c - rear.B);
    front.z = max(min(x.ends(2) - front.B / 2, x.hi - c - front.B), x.lo + c);
    qj.z = rear.z - qj.B;
    b = [qj, rear, front];
    room = x.hi - x.lo - 2 * c;
    if front.B > room + 1e-9
        ids = struct('pinion', 'pinion', 'mid', 'mid_shaft', 'idler', 'idler_pinion');
        name = gbd.calc.shared.say(['cad_part_' ids.(shaft)]);
        tight = gbd.cad.plan.finding('bearing_tight', name, front.B, room);
    end
end
end

function b = sized(position, kind, kB, d, sel)
% One bearing without its place.
D = gbd.cad.rule('bearing_D_slope') * d + gbd.cad.rule('bearing_D_offset');
b = struct('position', position, 'kind', kind, 'kB', kB, 'd', d, 'D', D, ...
    'B', gbd.cad.rule('bearing_B_ratio') * D * kB, 'z', NaN, 'sel', [], 'D_shaft', D);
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
