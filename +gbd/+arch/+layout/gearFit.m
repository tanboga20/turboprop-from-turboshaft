function why = gearFit(gears, d_o, in)
%GEARFIT Whether each gear of a design fits on its shaft with a hub wall of a rim's depth.
%   why = gbd.arch.layout.gearFit(gears, d_o, in)
%
%   A gear sits on its shaft (or is cut on it) only when its root circle leaves a wall
%   between the root and the shaft at least as deep as the rim the app takes under the
%   root of a gear, h_rim = rim m (legacy rgb_inputs.rim, 3 modules, the rim of the
%   planet bore): d_f - d_o >= 2 h_rim, written as the hub wall h_hub = (d_f - d_o)/2 >=
%   h_rim. The root diameter of a gear without profile shift is d_f = d - 2.5 m_n (the
%   dedendum 1.25 m_n of the ISO 53 basic rack the stages are sized with).
%   gears is a struct array, one element per gear, with the fields name (its tag in the
%   reading: '1' gives h_hub,1), shaft (the code of the shaft it sits on: 'in', 'mid' or
%   'prop'), d (pitch diameter [mm]) and m (normal module [mm]); d_o a struct with the
%   outer diameter of each of these shafts by its code [mm]; in the legacy-form inputs
%   (its rim). why is {} when every gear fits, else {'fit', reading} for
%   gbd.arch.select.countCause: the reading (gbd.arch.select.reading) of the gear nearest
%   to failing, h_hub,<name> against h_rim [mm] with its shaft.
%   gbd.arch.layout.shaftFailure checks the gears of M0, M2, M3 and M4 with it. M1 does
%   not, so that the T700 study stays that of the earlier project (gbd.arch.m1.run: a limit
%   its guide of layout.shafts states).

why = {};
if isempty(gears)
    return
end
gears = reshape(gears, [], 1);
rows = cell(numel(gears), 5);
for k = 1:numel(gears)
    g = gears(k);
    rows(k, :) = {['h_hub,' g.name], (g.d - 2.5 * g.m - d_o.(g.shaft)) / 2, '>=', in.rim * g.m, 'mm'};
end
r = gbd.arch.select.reading(rows, {gears.shaft}');
if r.margin < 1
    why = {'fit', r};
end
end
